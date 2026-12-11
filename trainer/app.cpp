#include "app.h"

#include <imgui.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <thread>

#define NOMINMAX
#include <windows.h>
#include <shellapi.h>

namespace wxtrainer {

namespace {

namespace fs = std::filesystem;

constexpr unsigned kBlue = IM_COL32(106, 168, 255, 255), kGold = IM_COL32(200, 168, 92, 255), kDim = IM_COL32(138, 143, 156, 255),
                   kOk = IM_COL32(92, 200, 122, 255);
const ImVec4 kOkText(0.36f, 0.78f, 0.48f, 1), kBadText(0.88f, 0.48f, 0.42f, 1), kDimText(0.54f, 0.56f, 0.61f, 1);

std::string read_file(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

// 덱 파일의 "name"·"format"(맨 앞쪽에 있다)
std::string json_field(const std::string& t, const char* key) {
  const std::string k = std::string("\"") + key + "\"";
  const size_t at = t.find(k);
  if (at == std::string::npos) return {};
  const size_t q = t.find('"', t.find(':', at + k.size()));
  const size_t e = q == std::string::npos ? q : t.find('"', q + 1);
  return e == std::string::npos ? std::string{} : t.substr(q + 1, e - q - 1);
}

std::string lower(std::string s) {
  for (auto& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  return s;
}

std::string fmt_time(double sec) {
  const long long s = static_cast<long long>(std::max(sec, 0.0));
  char buf[64];
  if (s >= 3600) std::snprintf(buf, sizeof buf, "%lld시간 %lld분", s / 3600, s % 3600 / 60);
  else std::snprintf(buf, sizeof buf, "%lld분 %lld초", s / 60, s % 60);
  return buf;
}

double now_sec() { return static_cast<double>(GetTickCount64()) / 1000.0; }

void open_path(const fs::path& p) { ShellExecuteW(nullptr, L"open", p.wstring().c_str(), nullptr, nullptr, SW_SHOWNORMAL); }

void help(const char* text) {
  ImGui::SameLine();
  ImGui::TextDisabled("(?)");
  if (ImGui::IsItemHovered()) ImGui::SetTooltip("%s", text);
}

}  // namespace

App::App(const std::string& root) {
  paths_.root = fs::path(root);
  set_[1].units = 5, set_[1].games = 2000;
  set_[2].units = 5, set_[2].games = 1000;
  set_[3].units = 1, set_[3].games = 2000;
  set_[4].units = 1;
  set_[5].units = 1, set_[5].games = 500, set_[5].horizon = 3;
  set_[6].units = 5, set_[6].games = 2000;
  set_[7].units = 1, set_[7].trees = 600, set_[7].min_leaf = 300;
  set_[8].units = 20, set_[8].games = 2000;  // 신경망 PPO: 누적 목표 세대, 세대당 기록 판수
  // 대전 스레드: CPU 하나는 화면·다른 일에 남긴다
  const int cpus = static_cast<int>(std::thread::hardware_concurrency());
  for (auto& s : set_) s.threads = std::max(1, cpus - 1);
  load_decks();
  backups_ = wxjob::backups(paths_);
  for (const auto& k : wxjob::kinds()) load_history(k.id);
  load_staged("train");
}

void App::dev_set(const std::string& kind, int units, int games) {
  for (int i = 0; i < static_cast<int>(wxjob::kinds().size()); ++i)
    if (kind == wxjob::kinds()[static_cast<size_t>(i)].id) kind_ = i;
  Settings& s = set_[static_cast<size_t>(kind_)];
  if (units > 0) s.units = units;
  if (games > 0) s.games = games, s.validate = games, s.holdout = games;
}

const char* App::kind_id() const { return wxjob::kinds()[static_cast<size_t>(kind_)].id; }

std::string App::runner_exe() const {
  wchar_t buf[MAX_PATH];
  GetModuleFileNameW(nullptr, buf, MAX_PATH);
  const fs::path beside = fs::path(buf).parent_path() / "wx_runner.exe";
  if (fs::exists(beside)) return beside.string();
  return WX_RUNNER_EXE;
}

void App::load_decks() {
  decks_.clear();
  std::error_code ec;
  for (const auto& f : fs::directory_iterator(paths_.root / "decks", ec)) {
    if (f.path().extension() != ".json") continue;
    const std::string head = read_file(f.path()).substr(0, 400);
    Deck d;
    d.stem = f.path().stem().string();
    d.name = json_field(head, "name");
    d.format = json_field(head, "format");
    d.built = d.name.find("시험") == std::string::npos;
    decks_.push_back(std::move(d));
  }
  std::sort(decks_.begin(), decks_.end(), [](const Deck& a, const Deck& b) { return a.stem < b.stem; });
  select_where([](const Deck& d, const std::string&) { return d.stem.rfind("AI_", 0) == 0; }, "");
}

void App::select_where(bool (*pred)(const Deck&, const std::string&), const std::string& arg) {
  for (auto& d : decks_) d.on = pred(d, arg);
}

void App::load_staged(const std::string& kind) {
  wxjob::Job j;
  std::string err;
  if (!wxjob::load_job(paths_, kind, j, err)) return;
  const auto k = static_cast<size_t>(kind == "train" ? 0 : kind == "value" ? 1 : kind == "branch" ? 2 : kind == "tags" ? 3 : kind == "model" ? 4 : kind == "vcheck" ? 5 : kind == "vstates" ? 6 : kind == "vtree" ? 7 : 8);
  Settings& s = set_[k];
  auto o = [&](const char* n, double def) {
    const auto it = j.opt.find(n);
    return it == j.opt.end() ? def : it->second;
  };
  s.units = j.units;
  s.seed = static_cast<int>(j.seed);
  s.games = static_cast<int>(o("games", s.games));
  s.pairs = static_cast<int>(o("pairs", s.pairs));
  s.validate = static_cast<int>(o("validate", s.validate));
  s.adopt_z = static_cast<float>(o("adopt_z", s.adopt_z));
  s.holdout = static_cast<int>(o("holdout", s.holdout));
  s.lambda = static_cast<float>(o("lambda", s.lambda));
  s.alpha = static_cast<float>(o("alpha", s.alpha));
  s.horizon = static_cast<int>(o("horizon", s.horizon));
  s.picks = static_cast<int>(o("picks", 0));
  s.threads = static_cast<int>(o("threads", s.threads));
  s.vs_end = o("vs_end", 0) != 0;
  s.vtree = o("vtree", 0) != 0;
  s.every = static_cast<int>(o("every", s.every));
  s.trees = static_cast<int>(o("trees", s.trees));
  s.depth = static_cast<int>(o("depth", s.depth));
  s.min_leaf = static_cast<int>(o("min_leaf", s.min_leaf));
  s.lr = static_cast<float>(o("lr", s.lr));
  s.eval_every = static_cast<int>(o("eval_every", s.eval_every));
  s.eval_games = static_cast<int>(o("eval_games", s.eval_games));
  if (!j.decks.empty()) {
    for (auto& d : decks_) d.on = std::find(j.decks.begin(), j.decks.end(), d.stem) != j.decks.end();
  }
}

// staging/<종류>/history.jsonl: 받은 세대·지표 줄(이어 할 때 그래프를 잇는다)
void App::load_history(const std::string& kind) {
  if (kind == "train") gens_.clear();
  if (kind == "value") metric_[0].clear(), metric_[1].clear();
  if (kind == "branch") metric_[2].clear();
  if (kind == "tags") metric_[3].clear();
  if (kind == "model") metric_[4].clear();
  if (kind == "vcheck") metric_[5].clear(), metric_[6].clear();
  if (kind == "vstates") metric_[7].clear();
  if (kind == "vtree") metric_[8].clear();
  if (kind == "ppo") ppo_gens_.clear(), metric_[9].clear();
  std::ifstream f(paths_.staging(kind) / "history.jsonl", std::ios::binary);
  for (std::string line; std::getline(f, line);) {
    wxjob::Line l;
    if (!wxjob::parse_line(line, l)) continue;
    if (l.type == "gen") (kind == "ppo" ? ppo_gens_ : gens_).push_back({static_cast<int>(l.num("gen")), l.num("validate"), l.num("built"), l.num("lower"), l.num("adopted") != 0});
    else if (l.type == "metric" && kind == "ppo") metric_[9].push_back({l.num("gen"), l.num("kl")});
    else if (l.type == "metric" && kind == "value") metric_[0].push_back({l.num("games"), l.num("logloss")}), metric_[1].push_back({l.num("games"), l.num("acc")});
    else if (l.type == "metric" && kind == "branch") metric_[2].push_back({l.num("games"), l.num("cells")});
    else if (l.type == "metric" && kind == "tags") metric_[3].push_back({l.num("games"), l.num("cells")});
    else if (l.type == "metric" && kind == "model") metric_[4].push_back({l.num("trees"), l.num("mse")});
    else if (l.type == "metric" && kind == "vstates") metric_[7].push_back({l.num("games"), l.num("rows")});
    else if (l.type == "metric" && kind == "vtree") metric_[8].push_back({l.num("trees"), l.num("mse")});
    else if (l.type == "metric" && kind == "vcheck") metric_[5].push_back({l.num("games"), l.num("concord")}), metric_[6].push_back({l.num("games"), l.num("concord_life")});
  }
}

void App::log(const std::string& line) {
  log_.push_back(line);
  while (log_.size() > 400) log_.pop_front();
}

// ── 실행 ──

void App::start_new() {
  wxjob::Job j;
  j.kind = kind_id();
  const Settings& s = set_[static_cast<size_t>(kind_)];
  j.units = std::max(1, s.units);
  j.seed = static_cast<uint64_t>(std::max(1, s.seed));
  j.opt["games"] = s.games;
  j.opt["threads"] = std::max(1, s.threads);
  if (j.kind == "train") {
    j.opt["pairs"] = s.pairs;
    j.opt["validate"] = s.validate;
    j.opt["adopt_z"] = s.adopt_z;
  } else if (j.kind == "value") {
    j.opt["holdout"] = s.holdout;
    j.opt["lambda"] = s.lambda;
    j.opt["alpha"] = s.alpha;
  } else if (j.kind == "model") {
    j.units = 1;
    j.opt["trees"] = s.trees;
    j.opt["depth"] = s.depth;
    j.opt["min_leaf"] = s.min_leaf;
    j.opt["lr"] = s.lr;
  } else if (j.kind == "vcheck") {
    j.opt["horizon"] = s.horizon;
    j.opt["vtree"] = s.vtree;
  } else if (j.kind == "vstates") {
    j.opt["every"] = s.every;
  } else if (j.kind == "vtree") {
    j.units = 1;
    j.opt["trees"] = s.trees;
    j.opt["depth"] = s.depth;
    j.opt["min_leaf"] = s.min_leaf;
    j.opt["lr"] = s.lr;
  } else if (j.kind == "ppo") {
    j.opt["eval_every"] = std::max(1, s.eval_every);
    j.opt["eval_games"] = std::max(10, s.eval_games);
  } else if (j.kind == "branch") {
    j.opt["vtree"] = s.vtree;
    j.opt["horizon"] = s.horizon;
    j.opt["picks"] = s.picks;
    j.opt["vs_end"] = s.vs_end;
  }
  for (const auto& d : decks_)
    if (d.on) j.decks.push_back(d.stem);
  std::string err;
  if (!wxjob::start_job(paths_, j, s.fresh, err)) {
    error_ = err;
    return;
  }
  job_ = j;
  load_history(j.kind);
  log_.clear();
  session_frac0_ = 0;
  active_sec_ = 0;
  active_ = true;
  stopping_ = false;
  launch();
}

void App::resume_job() {
  std::string err;
  if (!wxjob::load_job(paths_, kind_id(), job_, err)) {
    error_ = err;
    return;
  }
  // 스레드 수는 결과에 영향이 없어 이어 할 때 바꿀 수 있다
  job_.opt["threads"] = std::max(1, set_[static_cast<size_t>(kind_)].threads);
  // 신경망 PPO: 목표 세대를 올려 더 배울 수 있다(ppo.py는 state.json의 세대부터 목표까지)
  if (job_.kind == "ppo") job_.units = std::max(job_.units, set_[static_cast<size_t>(kind_)].units);
  if (!wxjob::save_job(paths_, job_, err)) {
    error_ = err;
    return;
  }
  load_history(job_.kind);
  session_frac0_ = static_cast<double>(wxjob::units_done(paths_, job_)) / std::max(1, job_.units);
  active_sec_ = 0;
  active_ = true;
  stopping_ = false;
  launch();
}

bool App::launch() {
  const auto args = wxjob::runner_args(paths_, job_);
  if (args.empty()) {
    active_ = false;
    status_ = "끝. 결과를 확인하고 「채택」을 누르면 ai/data/로 옮긴다";
    return false;
  }
  uint32_t holder = 0;
  if (wxjob::locked(paths_, job_.kind, &holder)) {
    active_ = false;
    error_ = "같은 데이터 파일을 쓰는 학습이 이미 돌고 있음(pid " + std::to_string(holder) + ")";
    return false;
  }
  std::string err;
  const std::string prog = wxjob::program(paths_, job_);  // 러너가 아닌 종류(신경망 PPO: python)
  if (!proc_.start(prog.empty() ? runner_exe() : prog, args, paths_.root.string(), err)) {
    active_ = false;
    error_ = err;
    return false;
  }
  if (!wxjob::lock(paths_, job_.kind, proc_.pid(), &holder)) {  // 그 사이 다른 앱이 잡았다
    proc_.kill();
    active_ = false;
    error_ = "같은 데이터 파일을 쓰는 학습이 이미 돌고 있음(pid " + std::to_string(holder) + ")";
    return false;
  }
  done_at_launch_ = wxjob::units_done(paths_, job_);
  run_frac_ = 0;
  saw_end_ = false;
  stage_.clear();
  live_.clear();
  pairs_.clear();
  last_tick_ = now_sec();
  std::string cmd = prog.empty() ? "> wx_runner" : "> python";
  for (const auto& a : args) cmd += " " + a;
  log(cmd);
  status_ = "학습 중";
  error_.clear();
  return true;
}

void App::handle(const std::string& line) {
  wxjob::Line l;
  if (!wxjob::parse_line(line, l)) {
    log(line);
    return;
  }
  if (l.type == "progress") {
    const double total = l.num("total");
    run_frac_ = total > 0 ? l.num("done") / total : 0;
    const std::string st = l.str("stage");
    if (st != stage_) live_.clear(), stage_ = st;
    if (l.n.count("rate")) {
      live_rate_ = l.num("rate");
      live_.push_back({l.num("done"), live_rate_});
    }
  } else if (l.type == "pair") {
    pairs_.push_back({l.num("plus"), l.num("minus")});
  } else if (l.type == "gen" || l.type == "metric") {
    std::ofstream(paths_.staging(job_.kind) / "history.jsonl", std::ios::binary | std::ios::app) << line << "\n";
    if (job_.kind == "ppo") {
      if (l.type == "gen") {
        ppo_gens_.push_back({static_cast<int>(l.num("gen")), l.num("validate"), l.num("built"), -1, false});
        char buf[160];
        std::snprintf(buf, sizeof buf, "세대 %d 평가: 손 규칙 AI 상대 %.1f%% · 채택본 상대 %.1f%%", ppo_gens_.back().gen, ppo_gens_.back().validate * 100,
                      ppo_gens_.back().built * 100);
        log(buf);
      } else {
        metric_[9].push_back({l.num("gen"), l.num("kl")});
      }
    } else if (l.type == "gen") {
      gens_.push_back({static_cast<int>(l.num("gen")), l.num("validate"), l.num("built"), l.num("lower"), l.num("adopted") != 0});
      pairs_.clear();
      char buf[160];
      std::snprintf(buf, sizeof buf, "세대 %d: 검증 %.1f%% (하한 %.1f%%) %s", gens_.back().gen, gens_.back().validate * 100,
                    gens_.back().lower * 100, gens_.back().adopted ? "새 챔피언" : "그대로");
      log(buf);
    } else if (job_.kind == "value") {
      metric_[0].push_back({l.num("games"), l.num("logloss")});
      metric_[1].push_back({l.num("games"), l.num("acc")});
    } else if (job_.kind == "model") {
      metric_[4].push_back({l.num("trees"), l.num("mse")});
    } else if (job_.kind == "vstates") {
      metric_[7].push_back({l.num("games"), l.num("rows")});
    } else if (job_.kind == "vtree") {
      metric_[8].push_back({l.num("trees"), l.num("mse")});
    } else if (job_.kind == "vcheck") {
      metric_[5].push_back({l.num("games"), l.num("concord")});
      metric_[6].push_back({l.num("games"), l.num("concord_life")});
    } else {
      metric_[job_.kind == "tags" ? 3 : 2].push_back({l.num("games"), l.num("cells")});
    }
  } else if (l.type == "end") {
    saw_end_ = true;
  }
}

void App::poll() {
  const double t = now_sec();
  if (active_ && !proc_.suspended()) active_sec_ += t - last_tick_;
  last_tick_ = t;
  for (const auto& line : proc_.take_lines()) handle(line);
  if (!active_ || proc_.running()) return;
  for (const auto& line : proc_.take_lines()) handle(line);
  wxjob::unlock(paths_, job_.kind);
  if (stopping_) {
    active_ = false;
    status_ = "중지함. 끝낸 세대까지는 남아 있다(「이어 하기」)";
    return;
  }
  if (proc_.exit_code() != 0 || !saw_end_) {
    active_ = false;
    error_ = "러너가 비정상으로 끝남(코드 " + std::to_string(proc_.exit_code()) + "). 로그를 보고 「이어 하기」";
    return;
  }
  std::string err;
  if (!wxjob::finish_run(paths_, job_, err)) {
    active_ = false;
    error_ = err;
    return;
  }
  launch();  // 남은 묶음이 있으면 다음, 없으면 끝
}

void App::stop() {
  if (!active_) return;
  stopping_ = true;
  proc_.kill();
}

bool App::can_quit() {
  if (!active_) return true;
  popup_ = "quit";
  return false;
}

// ── 화면 ──

void App::draw() {
  poll();
  const ImGuiViewport* vp = ImGui::GetMainViewport();
  ImGui::SetNextWindowPos(vp->WorkPos);
  ImGui::SetNextWindowSize(vp->WorkSize);
  ImGui::Begin("AI 학습", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings |
                                       ImGuiWindowFlags_NoBringToFrontOnFocus);
  const float left = std::max(320.0f, ImGui::GetContentRegionAvail().x * 0.32f);
  ImGui::BeginChild("decks", ImVec2(left, 0), ImGuiChildFlags_Borders);
  draw_decks();
  ImGui::EndChild();
  ImGui::SameLine();
  ImGui::BeginChild("main", ImVec2(0, 0));
  draw_settings();
  ImGui::Separator();
  draw_run();
  ImGui::Separator();
  draw_results();
  ImGui::EndChild();
  draw_popups();
  ImGui::End();
}

void App::draw_decks() {
  int on = 0;
  for (const auto& d : decks_) on += d.on;
  ImGui::Text("덱 풀  %d / %zu개 선택", on, decks_.size());
  ImGui::BeginDisabled(active_);
  if (ImGui::Button("AI_*")) select_where([](const Deck& d, const std::string&) { return d.stem.rfind("AI_", 0) == 0; }, "");
  ImGui::SameLine();
  if (ImGui::Button("구축덱 전부")) select_where([](const Deck& d, const std::string&) { return d.built; }, "");
  help("러너 --built와 같다: 이름에 「시험」이 없는 덱 전부");
  ImGui::SameLine();
  if (ImGui::Button("모두 해제")) select_where([](const Deck&, const std::string&) { return false; }, "");
  ImGui::SetNextItemWidth(120);
  ImGui::InputText("##prefix", prefix_, sizeof prefix_);
  ImGui::SameLine();
  if (ImGui::Button("접두어로 더하기"))
    for (auto& d : decks_)
      if (prefix_[0] && d.stem.rfind(prefix_, 0) == 0) d.on = true;
  ImGui::SetNextItemWidth(-1);
  ImGui::InputTextWithHint("##search", "이름 검색(파일 이름·덱 이름)", search_, sizeof search_);
  const std::string q = lower(search_);
  std::vector<size_t> shown;
  for (size_t i = 0; i < decks_.size(); ++i)
    if (q.empty() || lower(decks_[i].stem).find(q) != std::string::npos || lower(decks_[i].name).find(q) != std::string::npos)
      shown.push_back(i);
  if (!q.empty()) {
    if (ImGui::SmallButton("검색 결과 모두 선택"))
      for (size_t i : shown) decks_[i].on = true;
    ImGui::SameLine();
    if (ImGui::SmallButton("검색 결과 모두 해제"))
      for (size_t i : shown) decks_[i].on = false;
  }
  ImGui::BeginChild("list");
  ImGuiListClipper clip;
  clip.Begin(static_cast<int>(shown.size()));
  while (clip.Step())
    for (int r = clip.DisplayStart; r < clip.DisplayEnd; ++r) {
      Deck& d = decks_[shown[static_cast<size_t>(r)]];
      ImGui::PushID(r);
      ImGui::Checkbox("##on", &d.on);
      ImGui::SameLine();
      ImGui::TextUnformatted(d.stem.c_str());
      if (!d.name.empty()) {
        ImGui::SameLine();
        ImGui::TextColored(kDimText, "%s · %s", d.name.c_str(), d.format.c_str());
      }
      ImGui::PopID();
    }
  ImGui::EndChild();
  ImGui::EndDisabled();
}

void App::draw_settings() {
  ImGui::BeginDisabled(active_);
  ImGui::TextUnformatted("학습 종류");
  for (int i = 0; i < static_cast<int>(wxjob::kinds().size()); ++i) {
    if (i % 4) ImGui::SameLine();
    if (ImGui::RadioButton(wxjob::kinds()[static_cast<size_t>(i)].label, kind_ == i) && kind_ != i) {
      kind_ = i;
      load_staged(kind_id());
    }
  }
  Settings& s = set_[static_cast<size_t>(kind_)];
  const float w = 140;
  ImGui::PushItemWidth(w);
  if (kind_ == 0) {
    ImGui::InputInt("세대 수", &s.units);
    ImGui::SameLine();
    ImGui::InputInt("후보 쌍", &s.pairs);
    help("한 세대에 챔피언을 ± 쌍으로 흔든 후보 수(후보는 2배)");
    ImGui::InputInt("판수(후보당)", &s.games);
    help("후보 하나가 챔피언과 두는 판 수(같은 시드로 자리를 바꿔 두 판씩)");
    ImGui::SameLine();
    ImGui::InputInt("검증 판수", &s.validate);
    ImGui::InputFloat("채택 z", &s.adopt_z, 0, 0, "%.2f");
    help("검증 승률 − z×표준오차가 50%를 넘으면 새 챔피언(1.64 = 한쪽 95%)");
  } else if (kind_ == 8) {
    // 신경망 PPO(nn/ppo.py): 러너 대신 python. 시작 정책은 채택된 ai/data/policy.pt
    const std::string py = wxjob::program(paths_, wxjob::Job{"ppo"});
    if (py == "python") ImGui::TextColored(kBadText, "nn/.venv가 없어 PATH의 python을 쓴다(torch가 깔려 있어야 한다)");
    else ImGui::TextColored(kDimText, "python: %s", py.c_str());
    ImGui::InputInt("목표 세대(누적)", &s.units);
    help("이 세대까지 배운다. 「이어 하기」는 끝낸 세대부터. 다 끝난 뒤에도 값을 올리고 「이어 하기」를 누르면 더 배운다");
    ImGui::SameLine();
    ImGui::InputInt("세대당 판수", &s.games);
    help("세대마다 지금 정책(온도 1)으로 리그 대전을 이만큼 두고 그 기록으로 갱신한다");
    ImGui::InputInt("평가 간격(세대)", &s.eval_every);
    help("이 세대마다 손 규칙 AI 상대·채택본 상대로 평가하고, 그 세대의 정책(gen_NNN)을 남긴다. 채택은 평가한 세대에서 고른다");
    ImGui::SameLine();
    ImGui::InputInt("평가 판수", &s.eval_games);
    help("평가 한 번에 두는 판수(상대마다). 2000판이면 오차가 약 ±1.1%p");
    ImGui::TextColored(kDimText, "시작 정책은 지금 채택된 ai/data/policy.pt. 덱 풀은 기록(학습) 대전에, 평가는 AI_* 덱으로 둔다");
  } else if (kind_ == 4 || kind_ == 7) {
    // 행동 이득 모델·트리 V: 기록으로 한 번에 학습한다(세대·덱 없음)
    const fs::path sp = paths_.data() / "samples" / (kind_ == 4 ? "branch.wxs" : "value.wxs");
    std::error_code ec;
    const uintmax_t bytes = fs::exists(sp, ec) ? fs::file_size(sp, ec) : 0;
    long long rows = 0;
    if (bytes >= 16) {
      std::ifstream f(sp, std::ios::binary);
      uint32_t h[4] = {};
      f.read(reinterpret_cast<char*>(h), 16);
      const uintmax_t row = 8 + 1 + 4 + 4ull * (h[1] + h[2]), head = 16ull + h[3];
      if (bytes > head && row > 13) rows = static_cast<long long>((bytes - head) / row);
    }
    if (kind_ == 4)
      ImGui::TextColored(kDimText, "기록: ai/data/samples/branch.wxs  후보 %lld줄(%.1f MB). 갈라 보기를 돌릴 때마다 쌓인다", rows, bytes / 1048576.0);
    else
      ImGui::TextColored(kDimText, "기록: ai/data/samples/value.wxs  상태 %lld줄(%.1f MB). 「V 상태 기록」으로 쌓는다", rows, bytes / 1048576.0);
    ImGui::InputInt("최대 나무 수", &s.trees);
    help("검증 오차가 30그루 동안 안 줄면 멈추고, 가장 좋았던 데까지만 남긴다");
    ImGui::SameLine();
    ImGui::InputInt("깊이", &s.depth);
    ImGui::InputFloat("학습률", &s.lr, 0, 0, "%.3f");
    ImGui::SameLine();
    ImGui::InputInt("잎 최소 줄 수", &s.min_leaf);
    help("잎 하나에 이보다 적은 후보가 남으면 더 나누지 않는다(크면 덜 외운다)");
    if (kind_ == 4) ImGui::TextColored(kDimText, "채택하면 AI가 읽지만, 가중치 action_model이 0이면 쓰지 않는다(A/B로 켤지 정한다)");
    else ImGui::TextColored(kDimText, "채택하면 ai/data/value_tree.json. 갈라 보기·V 진단에서 「트리 V」를 켜면 쓴다. 판정은 V 진단으로");
  } else {
    ImGui::InputInt("세대 수(묶음)", &s.units);
    help("러너 한 번 실행 = 한 묶음 = 한 세대. 묶음이 끝날 때마다 결과 파일이 남아, 멈췄다 이어 할 수 있다");
    ImGui::SameLine();
    ImGui::InputInt("묶음당 판수", &s.games);
    if (kind_ == 1) {
      ImGui::InputInt("검증 판수", &s.holdout);
      help("학습에 쓰지 않는 판(묶음마다 같은 판으로 학습 전후를 잰다)");
      ImGui::SameLine();
      ImGui::InputFloat("람다", &s.lambda, 0, 0, "%.2f");
      ImGui::SameLine();
      ImGui::InputFloat("학습률", &s.alpha, 0, 0, "%.3f");
    } else if (kind_ == 5) {
      ImGui::InputInt("비교 턴(horizon)", &s.horizon);
      help("갈라진 뒤 1..이 턴까지 V를 잰다. 이어 할 때는 같아야 한다");
      ImGui::TextColored(kDimText, "판마다 결정 하나를 갈래 4개로 판 끝까지 둔다. 「h턴 뒤 V 순서」가 실제 승패와 맞는지를 life_diff 하나와 비교한다");
      ImGui::Checkbox("트리 V(value_tree.json)", &s.vtree);
      help("끄면 선형 V(value.json). V를 바꿔 잴 때는 「처음부터」를 켠다(합계가 섞인다)");
      ImGui::TextColored(kDimText, "학습이 아니라 진단이다. 채택하면 합계·보고서만 ai/data·ai/reports로 옮긴다(AI는 읽지 않음)");
    } else if (kind_ == 6) {
      ImGui::InputInt("상태 간격", &s.every);
      help("판·자리마다 상태 이만큼 중 하나만 남긴다(이웃 상태는 거의 같다)");
      ImGui::TextColored(kDimText, "셀프 플레이 상태(판 특징, 승패)를 ai/data/samples/value.wxs에 바로 쌓는다(채택 없음). 트리 V의 재료");
    } else if (kind_ == 3) {
      ImGui::TextColored(kDimText, "효과가 고른 카드에 실제로 한 일(배니시·패로 등)을 모은다. 갈라 보기 전에 한 번 돌리고 채택한다");
    } else {
      ImGui::InputInt("비교 턴(horizon)", &s.horizon);
      ImGui::SameLine();
      ImGui::RadioButton("행동", &s.picks, 0);
      ImGui::SameLine();
      ImGui::RadioButton("카드 고르기", &s.picks, 1);
      ImGui::SameLine();
      ImGui::RadioButton("둘 다", &s.picks, 2);
      help("둘 다: 판마다 행동 선택·카드 고르기 중 하나를 갈라 본다. 행동 이득 모델 기록이 양쪽으로 쌓인다");
      ImGui::SameLine();
      ImGui::Checkbox("끝내기 대비(--vs-end)", &s.vs_end);
      ImGui::SameLine();
      ImGui::Checkbox("트리 V", &s.vtree);
      help("켜면 ai/data/value_tree.json, 끄면 ai/data/value.json(채택된 것)으로 이득을 잰다");
    }
  }
  ImGui::InputInt("스레드", &s.threads);
  help("대전을 동시에 두는 스레드 수(CPU 수까지). 결과는 스레드 수와 상관없이 같아 이어 할 때 바꿔도 된다");
  ImGui::SameLine();
  ImGui::InputInt("시드", &s.seed);
  if (kind_ != 8) {
    ImGui::SameLine();
    ImGui::Checkbox("처음부터(지금 결과 파일 없이)", &s.fresh);
    help("끄면 ai/data/의 지금 결과 파일을 복사해 거기서 이어 배운다");
  }
  ImGui::PopItemWidth();
  ImGui::EndDisabled();
}

void App::draw_run() {
  const std::string kind = kind_id();
  const bool running_here = active_ && job_.kind == kind;
  const bool other = active_ && job_.kind != kind;
  // 남아 있는 작업
  wxjob::Job staged;
  std::string err;
  const bool has_staged = !active_ && wxjob::load_job(paths_, kind, staged, err);
  const int staged_done = has_staged ? wxjob::units_done(paths_, staged) : 0;
  int on = 0;
  for (const auto& d : decks_) on += d.on;

  ImGui::BeginDisabled(active_ || (on == 0 && kind != "model" && kind != "vtree"));  // 행동 이득 모델·트리 V는 덱을 쓰지 않는다
  if (ImGui::Button("새로 시작", ImVec2(110, 0))) {
    if (has_staged) popup_ = "restart";
    else start_new();
  }
  ImGui::EndDisabled();
  ImGui::SameLine();
  // 신경망 PPO는 끝난 뒤에도 목표 세대를 올리면 이어 배운다
  const int target = kind == "ppo" ? std::max(staged.units, set_[static_cast<size_t>(kind_)].units) : staged.units;
  ImGui::BeginDisabled(!has_staged || staged_done >= target);
  if (ImGui::Button("이어 하기", ImVec2(110, 0))) resume_job();
  ImGui::EndDisabled();
  ImGui::SameLine();
  ImGui::BeginDisabled(!running_here);
  if (ImGui::Button(proc_.suspended() ? "다시 진행" : "일시정지", ImVec2(110, 0))) {
    if (proc_.suspended()) proc_.resume();
    else proc_.suspend();
  }
  ImGui::SameLine();
  if (ImGui::Button("중지", ImVec2(110, 0))) stop();
  ImGui::EndDisabled();
  if (other) {
    ImGui::SameLine();
    ImGui::TextColored(kDimText, "다른 종류(%s)가 학습 중", job_.kind.c_str());
  }

  const wxjob::Job& j = running_here ? job_ : staged;
  if (running_here || has_staged) {
    const int units = std::max(1, j.units);
    const int run_units = units - done_at_launch_;
    const double frac = running_here ? std::min(1.0, (done_at_launch_ + run_frac_ * (j.kind == "train" || j.kind == "ppo" ? run_units : 1)) / units)
                                     : static_cast<double>(staged_done) / units;
    char over[160];
    std::snprintf(over, sizeof over, "세대 %d / %d  (%.1f%%)", running_here ? std::min(units, static_cast<int>(frac * units) + 1) : staged_done,
                  units, frac * 100);
    ImGui::ProgressBar(static_cast<float>(frac), ImVec2(-1, 0), over);
    if (running_here) {
      const double gained = frac - session_frac0_;
      std::string line = (proc_.suspended() ? "일시정지 · " : "") + stage_ + " · 경과 " + fmt_time(active_sec_);
      if (gained > 0.001) line += " · 남은 시간 약 " + fmt_time(active_sec_ / gained * (1 - frac));
      if (live_rate_ >= 0 && j.kind == "train") {
        char r[64];
        std::snprintf(r, sizeof r, " · 이번 대전 승률 %.1f%%", live_rate_ * 100);
        line += r;
      }
      ImGui::TextUnformatted(line.c_str());
    } else {
      if (staged_done >= units) ImGui::TextColored(kDimText, "%d세대 모두 끝(덱 %zu개). 결과를 보고 채택하거나 버린다", units, j.decks.size());
      else ImGui::TextColored(kDimText, "남은 작업: %d세대 중 %d세대 끝(덱 %zu개). 「이어 하기」로 계속", units, staged_done, j.decks.size());
    }
  }
  if (!status_.empty()) ImGui::TextColored(kOkText, "%s", status_.c_str());
  if (!error_.empty()) ImGui::TextColored(kBadText, "%s", error_.c_str());

  // 그래프
  const float h = 190;
  if (kind == "train") {
    std::vector<Point> v, b, lo;
    for (const auto& g : gens_) v.push_back({double(g.gen), g.validate}), b.push_back({double(g.gen), g.built}), lo.push_back({double(g.gen), g.lower});
    const float half = (ImGui::GetContentRegionAvail().x - ImGui::GetStyle().ItemSpacing.x) * 0.5f;
    ImGui::BeginChild("c1", ImVec2(half, h + 30));
    chart("gens", "세대별 검증 승률(파랑 학습 덱 · 노랑 구축덱 · 회색 신뢰 하한)", {v, b, lo}, {kBlue, kGold, kDim}, 0.5, true, h);
    ImGui::EndChild();
    ImGui::SameLine();
    ImGui::BeginChild("c2", ImVec2(0, h + 30));
    chart("live", ("실시간 승률 · " + (stage_.empty() ? std::string("대기") : stage_)).c_str(), {live_}, {kOk}, 0.5, true, h);
    ImGui::EndChild();
    if (running_here && !pairs_.empty()) {
      std::string p = "후보 쌍(+/−):";
      for (const auto& [a, c] : pairs_) {
        char buf[48];
        std::snprintf(buf, sizeof buf, "  %.1f/%.1f", a * 100, c * 100);
        p += buf;
      }
      ImGui::TextUnformatted(p.c_str());
    }
  } else if (kind == "ppo") {
    std::vector<Point> rule, base;
    for (const auto& g : ppo_gens_) {
      if (g.validate >= 0) rule.push_back({double(g.gen), g.validate});
      if (g.built >= 0) base.push_back({double(g.gen), g.built});
    }
    const float half = (ImGui::GetContentRegionAvail().x - ImGui::GetStyle().ItemSpacing.x) * 0.5f;
    ImGui::BeginChild("c1", ImVec2(half, h + 30));
    chart("ppo", "평가 승률(파랑 손 규칙 AI 상대 · 노랑 채택본 상대, 50% = 같음)", {rule, base}, {kBlue, kGold}, 0.5, true, h);
    ImGui::EndChild();
    ImGui::SameLine();
    ImGui::BeginChild("c2", ImVec2(0, h + 30));
    chart("kl", "증류 정책과의 KL(세대별, 커지면 멀어진 것)", {metric_[9]}, {kOk}, -1, false, h);
    ImGui::EndChild();
  } else if (kind == "value") {
    const float half = (ImGui::GetContentRegionAvail().x - ImGui::GetStyle().ItemSpacing.x) * 0.5f;
    ImGui::BeginChild("c1", ImVec2(half, h + 30));
    chart("ll", "검증 로그 손실(낮을수록 좋음, 동전 0.693)", {metric_[0]}, {kBlue}, -1, false, h);
    ImGui::EndChild();
    ImGui::SameLine();
    ImGui::BeginChild("c2", ImVec2(0, h + 30));
    chart("acc", "검증 정확도", {metric_[1]}, {kOk}, 0.5, true, h);
    ImGui::EndChild();
  } else if (kind == "model") {
    ImGui::BeginChild("c1", ImVec2(0, h + 30));
    chart("mse", "검증 오차(나무 수, 낮을수록 좋음)", {metric_[4]}, {kBlue}, -1, false, h);
    ImGui::EndChild();
  } else if (kind == "vcheck") {
    ImGui::BeginChild("c1", ImVec2(0, h + 30));
    chart("vc", "마지막 비교 턴, 진행 중 쌍의 순서 일치율(파랑 V · 노랑 life_diff만, 50% = 동전)", {metric_[5], metric_[6]}, {kBlue, kGold}, 0.5, true, h);
    ImGui::EndChild();
  } else if (kind == "vstates") {
    ImGui::BeginChild("c1", ImVec2(0, h + 30));
    chart("vs", "쌓인 상태 줄 수(누적 판수)", {metric_[7]}, {kBlue}, -1, false, h);
    ImGui::EndChild();
  } else if (kind == "vtree") {
    ImGui::BeginChild("c1", ImVec2(0, h + 30));
    chart("vt", "검증 제곱 오차(나무 수, 낮을수록 좋음)", {metric_[8]}, {kBlue}, -1, false, h);
    ImGui::EndChild();
  } else if (kind == "tags") {
    ImGui::BeginChild("c1", ImVec2(0, h + 30));
    chart("tags", "고르기 키 수(누적 판수)", {metric_[3]}, {kBlue}, -1, false, h);
    ImGui::EndChild();
  } else {
    ImGui::BeginChild("c1", ImVec2(0, h + 30));
    chart("cells", "카드 점수표 칸 수(누적 판수)", {metric_[2]}, {kBlue}, -1, false, h);
    ImGui::EndChild();
  }
  // 로그
  ImGui::TextColored(kDimText, "러너 출력");
  ImGui::BeginChild("log", ImVec2(0, 150), ImGuiChildFlags_Borders);
  for (const auto& l : log_) ImGui::TextUnformatted(l.c_str());
  if (ImGui::GetScrollY() >= ImGui::GetScrollMaxY() - 4) ImGui::SetScrollHereY(1.0f);
  ImGui::EndChild();
}

void App::draw_ppo_results() {
  const std::vector<int> gens = wxjob::ppo_gens(paths_);
  const bool busy = active_ && job_.kind == "ppo";
  ImGui::TextUnformatted("결과(ai/data/staging/ppo/gen_NNN.wxn·.pt): 평가한 세대에서 골라 채택");
  if (ppo_pick_ < 0 || std::find(gens.begin(), gens.end(), ppo_pick_) == gens.end()) ppo_pick_ = gens.empty() ? -1 : gens.back();
  auto label = [&](int g) {
    char buf[128];
    for (const auto& e : ppo_gens_)
      if (e.gen == g) {
        std::snprintf(buf, sizeof buf, "%d세대 (손 규칙 AI %.1f%% · 채택본 %.1f%%)", g, e.validate * 100, e.built * 100);
        return std::string(buf);
      }
    std::snprintf(buf, sizeof buf, "%d세대", g);
    return std::string(buf);
  };
  ImGui::SetNextItemWidth(360);
  if (ImGui::BeginCombo("##ppo_gen", gens.empty() ? "(평가한 세대 없음)" : label(ppo_pick_).c_str())) {
    for (int g : gens)
      if (ImGui::Selectable(label(g).c_str(), g == ppo_pick_)) ppo_pick_ = g;
    ImGui::EndCombo();
  }
  help("채택본 상대 승률이 50% 근처면 같은 실력이다(평가 판수의 오차를 생각해 고른다). 채택하면 프레임 혼자 하기 AI가 다음 대전부터 쓴다");
  ImGui::SameLine();
  ImGui::BeginDisabled(gens.empty() || busy);
  if (ImGui::Button("채택", ImVec2(110, 0))) popup_ = "adopt_ppo";
  ImGui::SameLine();
  if (ImGui::Button("버리기", ImVec2(110, 0))) popup_ = "discard";
  ImGui::EndDisabled();
  ImGui::SameLine();
  const fs::path rep = paths_.staging("ppo") / "log.md";
  ImGui::BeginDisabled(!fs::exists(rep));
  if (ImGui::Button("보고서 열기", ImVec2(110, 0))) open_path(rep);
  ImGui::EndDisabled();
  ImGui::SameLine();
  if (ImGui::Button("폴더 열기", ImVec2(110, 0))) {
    std::error_code ec;
    fs::create_directories(paths_.staging("ppo"), ec);
    open_path(paths_.staging("ppo"));
  }
}

void App::draw_results() {
  const std::string kind = kind_id();
  if (kind == "ppo") {
    draw_ppo_results();
    goto backups;
  }
  {
  const wxjob::Kind* k = wxjob::find_kind(kind);
  const fs::path staged = paths_.staging(kind) / k->data_file;
  const bool has = *k->data_file && fs::exists(staged);
  const bool busy = active_ && job_.kind == kind;
  if (*k->data_file) ImGui::Text("결과(ai/data/staging/%s/%s)", kind.c_str(), k->data_file);
  else ImGui::TextUnformatted("결과는 ai/data/samples/에 바로 쌓인다(채택 없음). 「버리기」는 남은 작업만 지운다");
  ImGui::BeginDisabled(!(has || (!*k->data_file && fs::exists(paths_.staging(kind)))) || busy);
  ImGui::BeginDisabled(!*k->data_file);
  if (ImGui::Button("채택", ImVec2(110, 0))) popup_ = "adopt";
  ImGui::EndDisabled();
  ImGui::SameLine();
  if (ImGui::Button("버리기", ImVec2(110, 0))) popup_ = "discard";
  ImGui::EndDisabled();
  ImGui::SameLine();
  wxjob::Job j;
  j.kind = kind;
  const fs::path rep = wxjob::report_path(paths_, j);
  ImGui::BeginDisabled(rep.empty());
  if (ImGui::Button("보고서 열기", ImVec2(110, 0))) open_path(rep);
  ImGui::EndDisabled();
  ImGui::SameLine();
  if (ImGui::Button("폴더 열기", ImVec2(110, 0))) {
    std::error_code ec;
    fs::create_directories(paths_.staging(kind), ec);
    open_path(paths_.staging(kind));
  }
  if (!has && *k->data_file) {
    ImGui::SameLine();
    ImGui::TextColored(kDimText, "아직 없음");
  }
  }
backups:
  // 백업·되돌리기
  ImGui::TextUnformatted("백업(ai/data/backup/)");
  ImGui::SameLine();
  ImGui::SetNextItemWidth(320);
  const char* cur = backups_.empty() ? "(없음)" : backups_[static_cast<size_t>(std::clamp(backup_sel_, 0, int(backups_.size()) - 1))].c_str();
  if (ImGui::BeginCombo("##backup", cur)) {
    for (int i = 0; i < static_cast<int>(backups_.size()); ++i)
      if (ImGui::Selectable(backups_[static_cast<size_t>(i)].c_str(), i == backup_sel_)) backup_sel_ = i;
    ImGui::EndCombo();
  }
  ImGui::SameLine();
  ImGui::BeginDisabled(backups_.empty() || active_);
  if (ImGui::Button("되돌리기")) popup_ = "restore";
  ImGui::EndDisabled();
}

void App::draw_popups() {
  if (!popup_.empty()) {
    ImGui::OpenPopup(popup_.c_str());
    popup_.clear();
  }
  auto confirm = [&](const char* id, const char* text, auto on_yes) {
    ImGui::SetNextWindowPos(ImGui::GetMainViewport()->GetCenter(), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
    if (!ImGui::BeginPopupModal(id, nullptr, ImGuiWindowFlags_AlwaysAutoResize)) return;
    ImGui::TextUnformatted(text);
    if (ImGui::Button("예", ImVec2(100, 0))) {
      on_yes();
      ImGui::CloseCurrentPopup();
    }
    ImGui::SameLine();
    if (ImGui::Button("아니오", ImVec2(100, 0))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  };
  const std::string kind = kind_id();
  confirm("restart", "이 종류의 학습 결과가 staging에 남아 있다.\n지우고 새로 시작할까?", [&] { start_new(); });
  confirm("adopt", "staging의 결과를 ai/data/로 옮긴다.\n지금 파일은 ai/data/backup/<시각>/에 백업한다.", [&] {
    std::string err;
    if (wxjob::adopt(paths_, kind, err)) {
      status_ = "채택함. 이전 파일은 백업에 있다";
      error_.clear();
      load_history(kind);
    } else {
      error_ = err;
    }
    backups_ = wxjob::backups(paths_);
    backup_sel_ = 0;
  });
  confirm("adopt_ppo", "고른 세대의 정책을 ai/data/policy.wxn·policy.pt로 옮긴다.\n지금 파일은 ai/data/backup/<시각>/에 백업한다(학습 기록은 남는다).", [&] {
    std::string err;
    if (ppo_pick_ >= 0 && wxjob::adopt_ppo(paths_, ppo_pick_, err)) {
      status_ = "채택함: " + std::to_string(ppo_pick_) + "세대. 이전 정책은 백업에 있다";
      error_.clear();
    } else {
      error_ = err;
    }
    backups_ = wxjob::backups(paths_);
    backup_sel_ = 0;
  });
  confirm("discard", "staging의 결과와 남은 작업을 지운다.", [&] {
    std::error_code ec;
    fs::remove_all(paths_.staging(kind), ec);
    load_history(kind);
    status_ = "버림";
  });
  confirm("restore", "고른 백업의 파일을 ai/data/로 되돌린다.\n지금 파일도 백업에 남긴다.", [&] {
    std::string err;
    if (!backups_.empty() && wxjob::restore(paths_, backups_[static_cast<size_t>(backup_sel_)], err)) {
      status_ = "되돌림: " + backups_[static_cast<size_t>(backup_sel_)];
      error_.clear();
    } else {
      error_ = err;
    }
    backups_ = wxjob::backups(paths_);
    backup_sel_ = 0;
  });
  confirm("quit", "학습 중이다. 중지하고 닫을까?\n(끝낸 세대까지는 남아 「이어 하기」로 계속할 수 있다)", [&] {
    stop();
    poll();
    quit_ = true;
  });
}

void App::chart(const char* id, const char* title, const std::vector<std::vector<Point>>& series, const std::vector<unsigned>& colors,
                double ref, bool percent, float height) {
  ImGui::TextUnformatted(title);
  const ImVec2 p0 = ImGui::GetCursorScreenPos();
  const float w = std::max(ImGui::GetContentRegionAvail().x, 120.0f);
  ImGui::InvisibleButton(id, ImVec2(w, height));
  ImDrawList* dl = ImGui::GetWindowDrawList();
  dl->AddRectFilled(p0, ImVec2(p0.x + w, p0.y + height), IM_COL32(32, 34, 42, 255), 4);
  double x0 = 1e300, x1 = -1e300, y0 = 1e300, y1 = -1e300;
  size_t n = 0;
  for (const auto& s : series)
    for (const auto& p : s) x0 = std::min(x0, p.x), x1 = std::max(x1, p.x), y0 = std::min(y0, p.y), y1 = std::max(y1, p.y), ++n;
  if (n == 0) {
    dl->AddText(ImVec2(p0.x + 10, p0.y + height / 2 - 8), kDim, "아직 데이터 없음");
    return;
  }
  if (ref >= 0) y0 = std::min(y0, ref), y1 = std::max(y1, ref);
  const double pad = std::max((y1 - y0) * 0.1, percent ? 0.02 : 1e-3);
  y0 -= pad, y1 += pad;
  if (x1 <= x0) x0 -= 1, x1 += 1;
  const float l = 52, r = 10, t = 8, b = 18;
  auto X = [&](double x) { return p0.x + l + static_cast<float>((x - x0) / (x1 - x0)) * (w - l - r); };
  auto Y = [&](double y) { return p0.y + t + static_cast<float>((y1 - y) / (y1 - y0)) * (height - t - b); };
  for (int i = 0; i <= 4; ++i) {
    const double y = y0 + (y1 - y0) * i / 4;
    dl->AddLine(ImVec2(p0.x + l, Y(y)), ImVec2(p0.x + w - r, Y(y)), IM_COL32(48, 51, 62, 255));
    char buf[32];
    if (percent) std::snprintf(buf, sizeof buf, "%.1f%%", y * 100);
    else std::snprintf(buf, sizeof buf, "%.4g", y);
    dl->AddText(ImVec2(p0.x + 4, Y(y) - 8), kDim, buf);
  }
  if (ref >= 0) dl->AddLine(ImVec2(p0.x + l, Y(ref)), ImVec2(p0.x + w - r, Y(ref)), kOk, 1.0f);
  char xs[64];
  std::snprintf(xs, sizeof xs, "%.0f", x0);
  dl->AddText(ImVec2(p0.x + l, p0.y + height - b + 2), kDim, xs);
  std::snprintf(xs, sizeof xs, "%.0f", x1);
  dl->AddText(ImVec2(p0.x + w - r - ImGui::CalcTextSize(xs).x, p0.y + height - b + 2), kDim, xs);
  for (size_t si = 0; si < series.size(); ++si) {
    const auto& s = series[si];
    const unsigned c = colors[si % colors.size()];
    for (size_t i = 1; i < s.size(); ++i) dl->AddLine(ImVec2(X(s[i - 1].x), Y(s[i - 1].y)), ImVec2(X(s[i].x), Y(s[i].y)), c, 2.0f);
    if (s.size() <= 60)
      for (const auto& p : s) dl->AddCircleFilled(ImVec2(X(p.x), Y(p.y)), 3, c);
  }
  // 세대 그래프: 채택한 세대는 초록 고리
  if (std::string(id) == "gens")
    for (const auto& g : gens_)
      if (g.adopted) dl->AddCircle(ImVec2(X(g.gen), Y(g.validate)), 6, kOk, 0, 2);
  if (ImGui::IsItemHovered()) {
    const double mx = x0 + (ImGui::GetIO().MousePos.x - p0.x - l) / (w - l - r) * (x1 - x0);
    std::string tip;
    for (size_t si = 0; si < series.size(); ++si) {
      const auto& s = series[si];
      if (s.empty()) continue;
      const auto it = std::min_element(s.begin(), s.end(), [&](const Point& a, const Point& b) { return std::fabs(a.x - mx) < std::fabs(b.x - mx); });
      char buf[96];
      if (percent) std::snprintf(buf, sizeof buf, "%s%.0f: %.2f%%", tip.empty() ? "" : "\n", it->x, it->y * 100);
      else std::snprintf(buf, sizeof buf, "%s%.0f: %.4g", tip.empty() ? "" : "\n", it->x, it->y);
      tip += buf;
    }
    ImGui::SetTooltip("%s", tip.c_str());
  }
}

}  // namespace wxtrainer
