#include "repo_manager.h"

#include "strings.h"
#include <git2.h>

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <sstream>

#include "auth.h"
#include "card_db.h"
#include "json.h"

namespace wxframe {

namespace {

namespace fs = std::filesystem;

std::string git_message(const char* what) {
  const git_error* e = git_error_last();
  return std::string(what) + ": " + (e && e->message ? e->message : wxstr(1384));
}

struct Progress {
  const std::atomic<bool>* stop;
  std::atomic<int>* percent;
  const std::string* token;
  int auth_tries = 0;  // 서버가 인증을 요구한 횟수. 한 번 준 토큰이 거절되면 다시 부른다
};

int on_transfer(const git_indexer_progress* p, void* payload) {
  auto* pr = static_cast<Progress*>(payload);
  if (pr->percent && p->total_objects) pr->percent->store(static_cast<int>(p->received_objects * 100 / p->total_objects));
  return pr->stop && pr->stop->load() ? -1 : 0;  // 0이 아니면 받기를 멈춘다
}

// 비공개 저장소: 서버가 인증을 요구하면 불린다. 토큰이 없거나 이미 한 번 거절됐으면 멈춘다(→ NeedsAuth)
int on_credentials(git_credential** out, const char*, const char*, unsigned int allowed, void* payload) {
  auto* pr = static_cast<Progress*>(payload);
  if (pr->auth_tries++ > 0 || !pr->token || pr->token->empty() || !(allowed & GIT_CREDENTIAL_USERPASS_PLAINTEXT)) return -1;
  return git_credential_userpass_plaintext_new(out, "x-access-token", pr->token->c_str());
}

// 받기가 인증 때문에 실패했으면 NeedsAuth로 바꾼다. 토큰을 줬는데 거절됐으면 이유를 GitHub에 물어본다
void auth_failed(RepoStatus& st, const Progress& pr, const std::string& url) {
  if (!pr.auth_tries) return;
  st.state = RepoStatus::NeedsAuth;
  // 토큰을 줬는데 실패: 틀린 토큰은 401로 다시 묻고(auth_tries 2), 권한이 없으면 403으로 끝난다(auth_tries 1)
  st.message = pr.token && !pr.token->empty() ? token_problem(auth_key(url), *pr.token) : wxstr(1349);
}

// 네트워크 저장소만 이력 없이(depth 1) 받는다. libgit2의 로컬 전송은 얕은 받기를 못 한다(검사용 로컬 저장소)
int fetch_depth(const std::string& url) { return url.find("://") != std::string::npos && url.rfind("file://", 0) != 0 ? 1 : 0; }

// 원격의 기본 가지가 가리키는 커밋
bool remote_head(git_repository* repo, git_oid& out) {
  for (const char* ref : {"refs/remotes/origin/HEAD", "refs/remotes/origin/main", "refs/remotes/origin/master"})
    if (git_reference_name_to_id(&out, repo, ref) == 0) return true;
  return false;
}

}  // namespace

bool safe_repo_path(const std::string& path) {
  const fs::path p = fs::path(path).lexically_normal();
  if (p.empty() || p.has_root_path()) return false;
  auto it = p.begin();
  if (it == p.end() || *it != "repositories") return false;
  ++it;
  return it != p.end() && !it->empty() && *it != "." && *it != "..";
}

namespace {
// user: config/user_configs.json(사용자가 손으로 고친다, 릴리즈에 없어서 업데이트가 덮지 않는다). 코어 DLL·update_url은 읽지 않는다
bool read_repo_file(const std::string& path, std::vector<RepoConfig>& repos, std::string& update_url, std::string& err, bool user) {
  std::ifstream f(path, std::ios::binary);
  if (!f) {
    err = path + wxstr(1353);
    return false;
  }
  std::stringstream ss;
  ss << f.rdbuf();
  wxtest::Json j;
  if (!wxtest::parse_json(ss.str(), j) || !j.obj()) {
    err = path + wxstr(1352);
    return false;
  }
  if (auto* u = j.get("update_url"); !user && u && u->str()) update_url = *u->str();
  if (auto* list = j.get("repos"); list && list->arr())
    for (const auto& r : *list->arr()) {
      RepoConfig c;
      auto str = [&](const char* k) {
        const wxtest::Json* v = r.get(k);
        return v && v->str() ? *v->str() : std::string();
      };
      auto flag = [&](const char* k, bool def) {
        const wxtest::Json* v = r.get(k);
        return v && v->boolean() ? *v->boolean() : def;
      };
      c.url = str("url");
      c.name = str("repo_name");
      c.path = str("repo_path");
      c.has_core = !user && flag("has_core", false);
      c.should_update = flag("should_update", true);
      if (c.name.empty()) c.name = c.url;
      if (c.url.empty() || c.path.empty()) continue;
      if (c.url.rfind("https://", 0) != 0 || !safe_repo_path(c.path)) {
        err = path + ": " + c.name + wxstr(1383);
        continue;
      }
      // 같은 폴더를 두 저장소가 받으면 서로 덮는다: 먼저 적힌 것(기본 설정)만
      if (std::any_of(repos.begin(), repos.end(), [&](const RepoConfig& o) { return o.path == c.path; })) continue;
      repos.push_back(std::move(c));
    }
  return true;
}
}  // namespace

bool load_repo_config(const std::string& path, std::vector<RepoConfig>& repos, std::string& update_url, std::string& err) {
  if (!read_repo_file(path, repos, update_url, err, false)) return false;
  const std::string user = (fs::path(path).parent_path() / "user_configs.json").string();
  std::error_code ec;
  if (fs::exists(user, ec)) read_repo_file(user, repos, update_url, err, true);
  return true;
}

std::vector<std::string> repo_core_paths(const std::vector<RepoConfig>& repos, const std::string& dll) {
  std::vector<std::string> out;
  for (const auto& r : repos) {
    if (!r.has_core) continue;
    fs::path p = fs::path(r.path) / "bin" / dll;
    if (p.is_relative()) p = fs::path(wxtest::data_dir()) / p;
    std::error_code ec;
    if (fs::is_regular_file(p, ec)) out.push_back(p.lexically_normal().string());
  }
  return out;
}

RepoStatus RepoManager::update_one(const RepoConfig& cfg, const std::atomic<bool>* stop, std::atomic<int>* percent,
                                   bool fresh) {
  RepoStatus st;
  st.name = cfg.name;
  st.has_core = cfg.has_core;
  git_libgit2_init();
#ifdef __ANDROID__
  // OpenSSL은 안드로이드의 인증서 저장소를 못 읽는다. data.zip에 넣은 cacert.pem을 직접 알려 준다(환경 변수로는 실기기에서 안 먹었다)
  if (git_libgit2_opts(GIT_OPT_SET_SSL_CERT_LOCATIONS, (wxtest::data_dir() + "/cacert.pem").c_str(), nullptr) != 0)
    std::fprintf(stderr, "cacert: %s\n", git_error_last() ? git_error_last()->message : "?");
#endif
  fs::path dir = cfg.path;
  if (dir.is_relative()) dir = fs::path(wxtest::data_dir()) / dir;
  Progress pr{stop, percent, &cfg.token};
  git_repository* repo = nullptr;
  if (fresh) {
    std::error_code ec;
    fs::remove_all(dir, ec);
  }
  if (!fs::exists(dir / ".git")) {
    // 처음: clone
    std::error_code ec;
    fs::remove_all(dir, ec);  // 반쯤 받다 만 폴더
    fs::create_directories(dir.parent_path(), ec);
    git_clone_options opts = GIT_CLONE_OPTIONS_INIT;
    opts.fetch_opts.callbacks.transfer_progress = on_transfer;
    opts.fetch_opts.callbacks.payload = &pr;
    opts.fetch_opts.callbacks.credentials = on_credentials;
    opts.fetch_opts.depth = fetch_depth(cfg.url);  // 이력은 받지 않는다(DB·그림 같은 큰 파일이 바뀔 때마다 쌓이므로)
    if (git_clone(&repo, cfg.url.c_str(), dir.string().c_str(), &opts) != 0) {
      st.state = RepoStatus::Failed;
      st.message = git_message(wxstr(1382));
      auth_failed(st, pr, cfg.url);
    } else {
      st.state = RepoStatus::Done;
      st.changed = !git_repository_is_empty(repo);
      st.message = st.changed ? wxstr(1381) : wxstr(1378);
    }
  } else if (git_repository_open(&repo, dir.string().c_str()) != 0) {
    st.state = RepoStatus::Failed;
    st.message = git_message(wxstr(1380));
  } else {
    // 있으면: fetch 뒤 원격 최신으로(로컬 수정은 덮어쓴다)
    git_remote* remote = nullptr;
    git_fetch_options fo = GIT_FETCH_OPTIONS_INIT;
    fo.callbacks.transfer_progress = on_transfer;
    fo.callbacks.payload = &pr;
    fo.callbacks.credentials = on_credentials;
    fo.depth = fetch_depth(cfg.url);
    // 설정의 주소가 바뀌었으면(GitHub → 중계 서버 등) 받은 저장소의 원격 주소도 바꾼다
    if (git_remote_lookup(&remote, repo, "origin") == 0 && cfg.url != git_remote_url(remote)) {
      git_remote_free(remote);
      remote = nullptr;
      git_remote_set_url(repo, "origin", cfg.url.c_str());
    }
    if ((!remote && git_remote_lookup(&remote, repo, "origin") != 0) || git_remote_fetch(remote, nullptr, &fo, nullptr) != 0) {
      st.state = RepoStatus::Failed;
      st.message = git_message(wxstr(1379));
      auth_failed(st, pr, cfg.url);
    } else {
      git_oid target{}, head{};
      const bool has_head = git_reference_name_to_id(&head, repo, "HEAD") == 0;
      if (!remote_head(repo, target) && !has_head) {
        st.state = RepoStatus::Done;  // 아직 아무것도 올리지 않은 저장소
        st.message = wxstr(1378);
      } else if (!remote_head(repo, target)) {
        st.state = RepoStatus::Failed;
        st.message = wxstr(1377);
      } else if (has_head && git_oid_equal(&target, &head)) {
        // 예전 갱신이 파일을 못 바꾸고 HEAD만 옮겼을 수 있다(불러온 DLL이 잠겨 있던 때). 작업 폴더를 HEAD에 맞춘다
        git_checkout_options co = GIT_CHECKOUT_OPTIONS_INIT;
        co.checkout_strategy = GIT_CHECKOUT_FORCE;
        if (git_checkout_head(repo, &co) != 0) {
          st.state = RepoStatus::Failed;
          st.message = git_message(wxstr(1376));
        } else {
          st.state = RepoStatus::Done;
          st.message = wxstr(1375);
        }
      } else {
        git_object* obj = nullptr;
        if (git_object_lookup(&obj, repo, &target, GIT_OBJECT_COMMIT) != 0 ||
            git_reset(repo, obj, GIT_RESET_HARD, nullptr) != 0) {
          st.state = RepoStatus::Failed;
          st.message = git_message(wxstr(1374));
        } else {
          st.state = RepoStatus::Done;
          st.changed = true;
          st.message = wxstr(1373);
        }
        git_object_free(obj);
      }
    }
    git_remote_free(remote);
  }
  git_repository_free(repo);
  git_libgit2_shutdown();
  return st;
}

RepoManager::~RepoManager() {
  stop_ = true;
  if (worker_.joinable()) worker_.join();
}

void RepoManager::start(std::vector<RepoConfig> repos, int only, bool fresh) {
  if (running_) return;
  if (worker_.joinable()) worker_.join();
  {
    std::lock_guard<std::mutex> lock(mu_);
    if (only >= 0 && status_.size() == repos.size() && static_cast<size_t>(only) < repos.size()) {
      status_[only].state = RepoStatus::Waiting;
      status_[only].message = wxstr(1372);
      status_[only].changed = false;
      started_ = true;
      running_ = true;
      stop_ = false;
      worker_ = std::thread(&RepoManager::run, this, std::move(repos), only, fresh);
      return;
    }
    only = -1;
    status_.clear();
    for (const auto& r : repos) {
      RepoStatus s;
      s.name = r.name;
      s.has_core = r.has_core;
      s.message = r.should_update ? wxstr(1372) : wxstr(1371);
      if (!r.should_update) s.state = RepoStatus::Done;
      status_.push_back(s);
    }
  }
  started_ = true;
  running_ = true;
  stop_ = false;
  worker_ = std::thread(&RepoManager::run, this, std::move(repos), only, fresh);
}

void RepoManager::run(std::vector<RepoConfig> repos, int only, bool fresh) {
  for (size_t i = 0; i < repos.size() && !stop_; ++i) {
    if (only >= 0 ? static_cast<int>(i) != only : !repos[i].should_update) continue;
    {
      std::lock_guard<std::mutex> lock(mu_);
      current_ = i;
      status_[i].state = RepoStatus::Working;
      status_[i].message = wxstr(1370);
    }
    percent_ = 0;
    RepoStatus r = update_one(repos[i], &stop_, &percent_, fresh);
    std::lock_guard<std::mutex> lock(mu_);
    status_[i] = std::move(r);
  }
  running_ = false;
}

std::vector<RepoStatus> RepoManager::status() const {
  std::lock_guard<std::mutex> lock(mu_);
  std::vector<RepoStatus> out = status_;
  if (running_ && current_ < out.size()) out[current_].percent = percent_;
  return out;
}

}  // namespace wxframe
