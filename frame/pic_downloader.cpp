#include "pic_downloader.h"

#include <filesystem>
#include <fstream>
#include <sstream>

#include "auth.h"
#include "json.h"
#include "updater.h"

namespace wxframe {

namespace {

namespace fs = std::filesystem;

std::string extension_of(const std::string& url) {
  const size_t dot = url.rfind('.');
  if (dot == std::string::npos || url.find('/', dot) != std::string::npos) return {};
  std::string ext = url.substr(dot);
  for (char& c : ext) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  return ext;
}

}  // namespace

std::string pic_url(const std::string& tmpl, const std::string& stem) {
  std::string out = tmpl;
  for (size_t at = out.find("{cid}"); at != std::string::npos; at = out.find("{cid}", at + stem.size()))
    out.replace(at, 5, stem);
  return out;
}

bool load_pic_sources(const std::string& path, std::vector<PicSource>& out, std::string& err) {
  std::ifstream f(path, std::ios::binary);
  if (!f) {
    err = path + ": 없음";
    return false;
  }
  std::stringstream ss;
  ss << f.rdbuf();
  wxtest::Json j;
  if (!wxtest::parse_json(ss.str(), j) || !j.obj()) {
    err = path + ": JSON 형식 오류";
    return false;
  }
  if (auto* list = j.get("urls"); list && list->arr())
    for (const auto& u : *list->arr()) {
      auto str = [&](const char* k) {
        const wxtest::Json* v = u.get(k);
        return v && v->str() ? *v->str() : std::string();
      };
      if (str("type") != "pic") continue;
      PicSource s;
      s.url = str("url");
      s.name = str("name");
      if (s.name.empty()) s.name = s.url;
      const std::string ext = extension_of(s.url);
      if (s.url.rfind("https://", 0) != 0 || s.url.find("{cid}") == std::string::npos || (ext != ".jpg" && ext != ".png")) {
        err = path + ": 그림 주소 " + s.name + "은 건너뜀(https://…/{cid}.jpg 또는 .png여야 한다)";
        continue;
      }
      s.key = auth_key(s.url);
      out.push_back(std::move(s));
    }
  return true;
}

PicDownloader::~PicDownloader() {
  stop_ = true;
  cv_.notify_all();
  if (worker_.joinable()) worker_.join();
}

void PicDownloader::start(std::vector<PicSource> sources, const std::string& save_dir,
                          std::map<std::string, std::string> tokens, std::set<std::string> skip) {
  if (started_ || sources.empty()) return;
  for (auto& c : sources) {
    Source s;
    s.cfg = std::move(c);
    if (auto it = tokens.find(s.cfg.key); it != tokens.end()) s.token = it->second;
    if (skip.count(s.cfg.key)) s.access = Access::Skipped;
    sources_.push_back(std::move(s));
  }
  save_dir_ = save_dir;
  started_ = true;
  worker_ = std::thread(&PicDownloader::run, this);
}

void PicDownloader::request(const std::string& stem) {
  if (!started_) return;
  std::lock_guard<std::mutex> lock(mu_);
  if (!seen_.insert(stem).second) return;
  queue_.push_back(stem);
  cv_.notify_one();
}

std::vector<std::string> PicDownloader::take_done() {
  std::lock_guard<std::mutex> lock(mu_);
  std::vector<std::string> out;
  out.swap(done_);
  return out;
}

std::vector<PicDownloader::Auth> PicDownloader::auth_needed() const {
  std::lock_guard<std::mutex> lock(mu_);
  std::vector<Auth> out;
  std::set<std::string> keys;
  for (const auto& s : sources_)
    if (s.access == Access::NeedsAuth && keys.insert(s.cfg.key).second) out.push_back({s.cfg.key, s.cfg.name, s.message});
  return out;
}

std::vector<PicDownloader::SourceState> PicDownloader::states() const {
  std::lock_guard<std::mutex> lock(mu_);
  std::vector<SourceState> out;
  for (const auto& s : sources_)
    out.push_back({s.cfg.name, s.cfg.key, s.message, s.access == Access::NeedsAuth, s.access == Access::Skipped, s.saved, s.missing});
  return out;
}

void PicDownloader::set_token(const std::string& key, const std::string& token) {
  std::lock_guard<std::mutex> lock(mu_);
  for (auto& s : sources_)
    if (s.cfg.key == key) {
      s.token = token;
      s.access = Access::Unknown;
      s.message.clear();
    }
  for (const auto& stem : waiting_) queue_.push_back(stem);
  waiting_.clear();
  cv_.notify_one();
}

void PicDownloader::skip(const std::string& key) {
  std::lock_guard<std::mutex> lock(mu_);
  for (auto& s : sources_)
    if (s.cfg.key == key) s.access = Access::Skipped;
  // 그 출처를 기다리던 그림은 다른 출처로(없으면 「없음」)
  for (const auto& stem : waiting_) queue_.push_back(stem);
  waiting_.clear();
  cv_.notify_one();
}

void PicDownloader::retry() {
  std::lock_guard<std::mutex> lock(mu_);
  for (auto& s : sources_) {
    if (s.access == Access::Skipped || s.access == Access::Open) s.access = Access::Unknown;
    s.message.clear();
    s.missing = 0;
  }
  // 화면이 다시 요청하도록 잊는다(Textures도 다시 찾게 한다)
  for (const auto& stem : missing_) seen_.erase(stem);
  for (const auto& stem : waiting_) seen_.erase(stem);
  missing_.clear();
  waiting_.clear();
}

PicDownloader::Access PicDownloader::probe(const Source& s) {
  // GitHub: 저장소 정보가 보이면 공개(또는 토큰이 맞음) → 404는 그 그림이 없다는 뜻
  if (s.cfg.key.rfind("github.com/", 0) != 0) return Access::Unknown;
  const std::string api = "https://api.github.com/repos/" + s.cfg.key.substr(11);
  std::vector<uint8_t> body;
  std::string err;
  long status = 0;
  Updater::download(api, body, err, nullptr, &stop_, s.token.empty() ? std::string() : auth_header(api, s.token), &status);
  if (status == 200) return Access::Open;
  if (status == 401 || status == 403 || status == 404) return Access::NeedsAuth;
  return Access::Unknown;  // 네트워크 오류: 다음 그림에서 다시 본다
}

bool PicDownloader::fetch(const std::string& stem, bool& waiting) {
  waiting = false;
  for (size_t i = 0; i < sources_.size() && !stop_; ++i) {
    Source s;
    {
      std::lock_guard<std::mutex> lock(mu_);
      s = sources_[i];
    }
    if (s.access == Access::Skipped) continue;
    if (s.access == Access::NeedsAuth) {
      waiting = true;
      continue;
    }
    const std::string url = pic_url(s.cfg.url, stem);
    std::vector<uint8_t> bytes;
    std::string err;
    long status = 0;
    const bool ok = Updater::download(url, bytes, err, nullptr, &stop_, s.token.empty() ? std::string() : auth_header(url, s.token), &status);
    if (ok && !bytes.empty()) {
      std::error_code ec;
      fs::create_directories(save_dir_, ec);
      const fs::path dst = save_dir_ + "/" + stem + extension_of(s.cfg.url);
      const fs::path tmp = dst.string() + ".part";
      bool saved = false;
      {
        std::ofstream f(tmp, std::ios::binary | std::ios::trunc);
        f.write(reinterpret_cast<const char*>(bytes.data()), static_cast<std::streamsize>(bytes.size()));
        saved = static_cast<bool>(f);
      }
      if (saved) fs::rename(tmp, dst, ec);
      std::lock_guard<std::mutex> lock(mu_);
      if (!saved || ec) {
        fs::remove(tmp, ec);
        sources_[i].message = "저장 실패: " + dst.string();
        continue;
      }
      ++sources_[i].saved;
      return true;
    }
    Access a = s.access;
    std::string why;
    if (status == 401 || status == 403 || status == 404) {
      if (a == Access::Unknown) a = probe(s);
      if (a == Access::Unknown && s.cfg.key.rfind("github.com/", 0) != 0) a = status == 404 ? Access::Open : Access::NeedsAuth;
      if (a == Access::NeedsAuth && !s.token.empty()) why = token_problem(s.cfg.key, s.token);
    }
    std::lock_guard<std::mutex> lock(mu_);
    Source& live = sources_[i];
    if (live.token != s.token) {  // 받는 동안 토큰이 바뀌었다: 새 토큰으로 이 출처를 다시
      --i;
      continue;
    }
    if (a == Access::NeedsAuth) {
      live.access = Access::NeedsAuth;
      live.message = s.token.empty() ? "비공개 저장소: 토큰이 필요하다" : why;
      waiting = true;
      continue;
    }
    if (a == Access::Open) live.access = Access::Open;
    if (status == 404) ++live.missing;
    else if (!ok) live.message = err;
  }
  return false;
}

void PicDownloader::run() {
  while (!stop_) {
    std::string stem;
    {
      std::unique_lock<std::mutex> lock(mu_);
      cv_.wait(lock, [&] { return stop_ || !queue_.empty(); });
      if (stop_) return;
      stem = queue_.front();
      queue_.pop_front();
    }
    bool waiting = false;
    const bool saved = fetch(stem, waiting);
    std::lock_guard<std::mutex> lock(mu_);
    if (saved) done_.push_back(stem);
    else if (waiting) waiting_.insert(stem);
    else missing_.insert(stem);
  }
}

}  // namespace wxframe
