#include "job.h"

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <fstream>
#include <iterator>
#include <sstream>

#ifdef _WIN32
#define NOMINMAX
#include <windows.h>
#endif

namespace wxjob {

namespace {

bool g_enabled = false;

std::string escape(const std::string& v) {
  std::string o;
  for (const char c : v) {
    if (c == '"' || c == '\\') o += '\\', o += c;
    else if (c == '\n') o += "\\n";
    else if (static_cast<unsigned char>(c) < 0x20) o += ' ';
    else o += c;
  }
  return o;
}

std::string read_file(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

bool write_file(const fs::path& p, const std::string& text) {
  std::error_code ec;
  fs::create_directories(p.parent_path(), ec);
  const fs::path tmp = p.string() + ".tmp";
  {
    std::ofstream f(tmp, std::ios::binary);
    if (!f) return false;
    f << text;
  }
  fs::rename(tmp, p, ec);  // 읽는 쪽이 반쯤 쓴 파일을 보지 않게
  return !ec;
}

void skip_ws(const std::string& t, size_t& i) {
  while (i < t.size() && std::isspace(static_cast<unsigned char>(t[i]))) ++i;
}

bool read_string(const std::string& t, size_t& i, std::string& out) {
  if (i >= t.size() || t[i] != '"') return false;
  out.clear();
  for (++i; i < t.size(); ++i) {
    if (t[i] == '"') {
      ++i;
      return true;
    }
    if (t[i] == '\\' && i + 1 < t.size()) {
      ++i;
      out += t[i] == 'n' ? '\n' : t[i];
    } else {
      out += t[i];
    }
  }
  return false;
}

}  // namespace

// ── 한 줄 JSON ──

Out::Out(const char* type) : s_("{\"wx\":\"" + escape(type) + "\"") {}

Out& Out::str(const char* key, const std::string& v) {
  s_ += ",\"" + escape(key) + "\":\"" + escape(v) + "\"";
  return *this;
}

Out& Out::num(const char* key, double v) {
  char buf[64];
  std::snprintf(buf, sizeof buf, "%.10g", v);
  s_ += ",\"" + escape(key) + "\":" + buf;
  return *this;
}

void set_enabled(bool on) { g_enabled = on; }
bool enabled() { return g_enabled; }

void emit(const Out& o) {
  if (!g_enabled) return;
  std::printf("%s\n", o.line().c_str());
  std::fflush(stdout);
}

double Line::num(const std::string& k, double def) const {
  const auto it = n.find(k);
  return it == n.end() ? def : it->second;
}

std::string Line::str(const std::string& k, const std::string& def) const {
  const auto it = s.find(k);
  return it == s.end() ? def : it->second;
}

bool parse_line(const std::string& text, Line& out, bool need_type) {
  out = Line{};
  size_t i = 0;
  skip_ws(text, i);
  if (i >= text.size() || text[i] != '{') return false;
  ++i;
  for (;;) {
    skip_ws(text, i);
    if (i < text.size() && text[i] == '}') break;
    std::string k;
    if (!read_string(text, i, k)) return false;
    skip_ws(text, i);
    if (i >= text.size() || text[i] != ':') return false;
    ++i;
    skip_ws(text, i);
    if (i < text.size() && text[i] == '"') {
      std::string v;
      if (!read_string(text, i, v)) return false;
      if (k == "wx") out.type = v;
      else out.s[k] = v;
    } else if (text.compare(i, 4, "true") == 0 || text.compare(i, 5, "false") == 0) {
      const bool t = text[i] == 't';
      out.n[k] = t ? 1 : 0;
      i += t ? 4 : 5;
    } else {
      char* stop = nullptr;
      const double v = std::strtod(text.c_str() + i, &stop);
      if (stop == text.c_str() + i) return false;  // 배열·객체는 받지 않는다(평평한 것만)
      out.n[k] = v;
      i = static_cast<size_t>(stop - text.c_str());
    }
    skip_ws(text, i);
    if (i < text.size() && text[i] == ',') {
      ++i;
      continue;
    }
    if (i < text.size() && text[i] == '}') break;
    return false;
  }
  return !need_type || !out.type.empty();
}

// ── 학습 종류 ──

const std::vector<Kind>& kinds() {
  static const std::vector<Kind> k = {
      {"train", "가중치(--train)", "weights.json", ""},
      {"value", "승률 예측 V(--learn-value)", "value.json", "value.md"},
      {"branch", "갈라 보기(--branch)", "card_values.json", "branch.md"},
      {"tags", "행동 태그(--learn-tags)", "action_tags.json", "tags.md"},
      {"model", "행동 이득 모델(--fit-model)", "action_model.json", "action_model.md"},
      {"vcheck", "V 진단(--check-value)", "value_check.json", "value_check.md"},
      {"vstates", "V 상태 기록(--value-states)", "", "value_states.md"},  // 기록은 ai/data/samples/에 바로 쌓인다(채택 없음)
      {"vtree", "트리 V(--fit-value)", "value_tree.json", "value_tree.md"},
      // 신경망 PPO 셀프 플레이(nn/ppo.py, ai-design 3-7). 채택은 세대를 골라 adopt_ppo로(policy.wxn·policy.pt)
      {"ppo", "신경망 PPO(nn/ppo.py)", "policy.wxn", "log.md"},
  };
  return k;
}

const Kind* find_kind(const std::string& id) {
  for (const auto& k : kinds())
    if (id == k.id) return &k;
  return nullptr;
}

// ── 작업 ──

bool save_job(const Paths& p, const Job& j, std::string& err) {
  std::ostringstream s;
  s << "{\"kind\": \"" << escape(j.kind) << "\", \"units\": " << j.units << ", \"done_units\": " << j.done_units
    << ", \"start_gen\": " << j.start_gen << ", \"seed\": " << j.seed;
  for (const auto& [k, v] : j.opt) {
    char buf[64];
    std::snprintf(buf, sizeof buf, "%.6g", v);  // 화면의 float 값(0.7 → 0.6999999881)을 줄인다
    s << ", \"" << escape(k) << "\": " << buf;
  }
  s << "}\n";
  std::string decks;
  for (const auto& d : j.decks) decks += d + "\n";
  const fs::path dir = p.staging(j.kind);
  if (!write_file(dir / "job.json", s.str()) || !write_file(dir / "decks.txt", decks)) {
    err = "작업 파일을 쓰지 못함: " + dir.string();
    return false;
  }
  return true;
}

bool load_job(const Paths& p, const std::string& kind, Job& j, std::string& err) {
  const fs::path dir = p.staging(kind);
  Line l;
  if (!parse_line(read_file(dir / "job.json"), l, false)) {
    err = "작업 파일이 없거나 읽지 못함: " + (dir / "job.json").string();
    return false;
  }
  j = Job{};
  j.kind = l.str("kind", kind);
  for (const auto& [k, v] : l.n) {
    if (k == "units") j.units = static_cast<int>(v);
    else if (k == "done_units") j.done_units = static_cast<int>(v);
    else if (k == "start_gen") j.start_gen = static_cast<int>(v);
    else if (k == "seed") j.seed = static_cast<uint64_t>(v);
    else j.opt[k] = v;
  }
  std::istringstream ds(read_file(dir / "decks.txt"));
  for (std::string d; std::getline(ds, d);) {
    if (!d.empty() && d.back() == '\r') d.pop_back();
    if (!d.empty()) j.decks.push_back(d);
  }
  return true;
}

int file_generation(const fs::path& weights) {
  const std::string t = read_file(weights);
  const size_t at = t.find("\"generation\"");
  if (at == std::string::npos) return 0;
  const size_t colon = t.find(':', at);
  return colon == std::string::npos ? 0 : std::atoi(t.c_str() + colon + 1);
}

namespace {
// ppo.py의 state.json에서 끝낸 세대(처음 나오는 "gen")
int ppo_state_gen(const Paths& p) {
  const std::string s = read_file(p.staging("ppo") / "state.json");
  const size_t at = s.find("\"gen\"");
  if (at == std::string::npos) return 0;
  const size_t colon = s.find(':', at);
  return colon == std::string::npos ? 0 : std::atoi(s.c_str() + colon + 1);
}
}  // namespace

int units_done(const Paths& p, const Job& j) {
  if (j.kind == "train") return std::max(0, file_generation(p.staging("train") / "weights.json") - j.start_gen);
  if (j.kind == "ppo") return ppo_state_gen(p);  // ppo.py가 세대마다 state.json에 남긴다
  return j.done_units;
}

bool start_job(const Paths& p, Job& j, bool fresh, std::string& err) {
  const Kind* k = find_kind(j.kind);
  if (!k) {
    err = "모르는 학습 종류: " + j.kind;
    return false;
  }
  if (locked(p, j.kind)) {
    err = "같은 데이터 파일을 쓰는 학습이 돌고 있음";
    return false;
  }
  const fs::path dir = p.staging(j.kind);
  std::error_code ec;
  fs::remove_all(dir, ec);
  fs::create_directories(dir, ec);
  if (ec) {
    err = "폴더를 만들지 못함: " + dir.string();
    return false;
  }
  const fs::path src = p.data() / k->data_file;
  // ppo는 ppo.py가 ai/data/policy.pt에서 시작한다(채택할 세대는 따로 고른다)
  if (!fresh && *k->data_file && j.kind != "ppo" && fs::exists(src)) fs::copy_file(src, dir / k->data_file, fs::copy_options::overwrite_existing, ec);
  if (ec) {
    err = "결과 파일을 복사하지 못함: " + src.string();
    return false;
  }
  j.done_units = 0;
  j.start_gen = j.kind == "train" ? file_generation(dir / k->data_file) : 0;
  return save_job(p, j, err);
}

namespace {

std::string num_arg(double v) {
  char buf[64];
  std::snprintf(buf, sizeof buf, "%.6g", v);
  return buf;
}

}  // namespace

std::vector<std::string> runner_args(const Paths& p, const Job& j) {
  const int left = j.units - units_done(p, j);
  if (left <= 0) return {};
  const fs::path dir = p.staging(j.kind);
  auto opt = [&](const char* k, double def) {
    const auto it = j.opt.find(k);
    return it == j.opt.end() ? def : it->second;
  };
  std::vector<std::string> a;
  if (j.kind == "ppo") {
    // python nn/ppo.py: --gens는 누적 목표 세대(이어 하면 state.json에서 이어 간다). 평가는 손 규칙 AI와 지금 채택본(--base) 상대
    return {(p.root / "nn" / "ppo.py").string(), "--run", dir.string(), "--init", (p.data() / "policy.pt").string(), "--gens",
            std::to_string(j.units), "--games", num_arg(opt("games", 2000)), "--eval-every", num_arg(opt("eval_every", 5)),
            "--eval-games", num_arg(opt("eval_games", 1000)), "--threads", num_arg(std::max(1.0, opt("threads", 1))), "--seed",
            std::to_string(j.seed), "--deck-list", (dir / "decks.txt").string(), "--base", (p.data() / "policy.wxn").string(),
            "--progress-json"};
  }
  if (j.kind == "train") {
    a = {"--train", std::to_string(left), "--pairs", num_arg(opt("pairs", 4)), "--games", num_arg(opt("games", 400)),
         "--validate", num_arg(opt("validate", 2000)), "--adopt-z", num_arg(opt("adopt_z", 1.64)),
         "--weights", (dir / "weights.json").string(), "--reports", (dir / "reports").string()};
  } else if (j.kind == "value") {
    a = {"--learn-value", num_arg(opt("games", 2000)), "--holdout", num_arg(opt("holdout", 400)), "--lambda",
         num_arg(opt("lambda", 0.7)), "--alpha", num_arg(opt("alpha", 0.05)), "--out", (dir / "value.json").string(),
         "--report", (dir / "value.md").string()};
  } else if (j.kind == "branch") {
    a = {"--branch", num_arg(opt("games", 1000)), "--horizon", num_arg(opt("horizon", 2)), "--value",
         (p.data() / (opt("vtree", 0) != 0 ? "value_tree.json" : "value.json")).string(), "--out", (dir / "card_values.json").string(), "--report", (dir / "branch.md").string()};
    if (opt("picks", 0) == 2) a.push_back("--both");
    else if (opt("picks", 0) != 0) a.push_back("--picks");
    // 행동 이득 모델(ai-design 3-6) 기록은 채택과 상관없이 쌓는다(ai/data/samples/, git 제외)
    a.insert(a.end(), {"--samples", (p.data() / "samples" / "branch.wxs").string()});
    if (opt("vs_end", 0) != 0) a.push_back("--vs-end");
  } else if (j.kind == "model") {
    // 갈라 보기가 쌓은 기록(ai/data/samples/branch.wxs)으로 학습. 덱·판은 쓰지 않는다
    a = {"--fit-model", (p.data() / "samples" / "branch.wxs").string(), "--out", (dir / "action_model.json").string(), "--report",
         (dir / "action_model.md").string(), "--trees", num_arg(opt("trees", 400)), "--depth", num_arg(opt("depth", 5)), "--lr",
         num_arg(opt("lr", 0.05)), "--min-leaf", num_arg(opt("min_leaf", 100))};
  } else if (j.kind == "vcheck") {
    // 갈래를 판 끝까지 두고 V 순서 대 실제 승패. V는 채택된 ai/data/value.json
    a = {"--check-value", num_arg(opt("games", 500)), "--horizon", num_arg(opt("horizon", 3)), "--value",
         (p.data() / (opt("vtree", 0) != 0 ? "value_tree.json" : "value.json")).string(),
         "--out", (dir / "value_check.json").string(), "--report", (dir / "value_check.md").string()};
  } else if (j.kind == "vstates") {
    // 트리 V 재료(ai-design 3-4c). 채택과 상관없이 ai/data/samples/value.wxs에 쌓는다
    a = {"--value-states", num_arg(opt("games", 2000)), "--states", (p.data() / "samples" / "value.wxs").string(), "--every",
         num_arg(opt("every", 4)), "--report", (dir / "value_states.md").string()};
  } else if (j.kind == "vtree") {
    a = {"--fit-value", (p.data() / "samples" / "value.wxs").string(), "--out", (dir / "value_tree.json").string(), "--report",
         (dir / "value_tree.md").string(), "--linear", (p.data() / "value.json").string(), "--trees", num_arg(opt("trees", 400)), "--depth",
         num_arg(opt("depth", 5)), "--lr", num_arg(opt("lr", 0.05)), "--min-leaf", num_arg(opt("min_leaf", 100))};
  } else if (j.kind == "tags") {
    a = {"--learn-tags", num_arg(opt("games", 2000)), "--out", (dir / "action_tags.json").string(), "--report", (dir / "tags.md").string()};
  } else {
    return {};
  }
  a.insert(a.end(), {"--seed", std::to_string(j.seed), "--deck-list", (dir / "decks.txt").string(), "--progress-json"});
  if (opt("threads", 1) > 1) a.insert(a.end(), {"--threads", num_arg(opt("threads", 1))});
  return a;
}

std::string program(const Paths& p, const Job& j) {
  if (j.kind != "ppo") return {};
  const fs::path venv = p.root / "nn" / ".venv" / "Scripts" / "python.exe";
  return fs::exists(venv) ? venv.string() : std::string("python");
}

bool finish_run(const Paths& p, Job& j, std::string& err) {
  if (j.kind != "train" && j.kind != "ppo") ++j.done_units;  // train·ppo는 세대마다 결과 파일에 남긴다
  return save_job(p, j, err);
}

fs::path report_path(const Paths& p, const Job& j) {
  const fs::path dir = p.staging(j.kind);
  if (j.kind == "train") {
    const int gen = file_generation(dir / "weights.json");
    const fs::path r = dir / "reports" / ("gen-" + std::to_string(gen) + ".md");
    return fs::exists(r) ? r : fs::path{};
  }
  const Kind* k = find_kind(j.kind);
  if (!k || !*k->report || !fs::exists(dir / k->report)) return {};
  return dir / k->report;
}

// ── 잠금 ──

bool process_alive(uint32_t pid) {
  if (pid == 0) return false;
#ifdef _WIN32
  HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!h) return false;
  DWORD code = 0;
  const bool alive = GetExitCodeProcess(h, &code) && code == STILL_ACTIVE;
  CloseHandle(h);
  return alive;
#else
  return true;
#endif
}

bool locked(const Paths& p, const std::string& kind, uint32_t* holder) {
  const uint32_t pid = static_cast<uint32_t>(std::strtoul(read_file(p.lock(kind)).c_str(), nullptr, 10));
  if (holder) *holder = pid;
  return process_alive(pid);
}

bool lock(const Paths& p, const std::string& kind, uint32_t pid, uint32_t* holder) {
  uint32_t h = 0;
  if (locked(p, kind, &h) && h != pid) {
    if (holder) *holder = h;
    return false;
  }
  return write_file(p.lock(kind), std::to_string(pid) + "\n");
}

void unlock(const Paths& p, const std::string& kind) {
  std::error_code ec;
  fs::remove(p.lock(kind), ec);
}

// ── 채택·백업·되돌리기 ──

std::string now_stamp() {
  const std::time_t t = std::time(nullptr);
  std::tm tm{};
#ifdef _WIN32
  localtime_s(&tm, &t);
#else
  localtime_r(&t, &tm);
#endif
  char buf[32];
  std::strftime(buf, sizeof buf, "%Y-%m-%d_%H%M%S", &tm);
  return buf;
}

namespace {

// ai/data/<name>을 backup/<stamp>/로. 없던 파일이면 「<name>.absent」 표시(되돌리면 지운다)
bool backup_one(const Paths& p, const std::string& stamp, const std::string& name, std::string& err) {
  const fs::path dir = p.backups() / stamp;
  std::error_code ec;
  fs::create_directories(dir, ec);
  const fs::path cur = p.data() / name;
  if (fs::exists(cur)) fs::copy_file(cur, dir / name, fs::copy_options::overwrite_existing, ec);
  else write_file(dir / (name + ".absent"), "");
  if (ec) err = "백업하지 못함: " + cur.string();
  return !ec;
}

}  // namespace

bool adopt(const Paths& p, const std::string& kind, std::string& err, std::string stamp) {
  const Kind* k = find_kind(kind);
  if (!k) {
    err = "모르는 학습 종류: " + kind;
    return false;
  }
  if (locked(p, kind)) {
    err = "학습이 돌고 있어 채택할 수 없음(먼저 중지)";
    return false;
  }
  const fs::path dir = p.staging(kind), src = dir / k->data_file;
  if (!*k->data_file) {
    err = "채택할 결과가 없는 종류(기록은 바로 쌓인다)";
    return false;
  }
  if (!fs::exists(src)) {
    err = "채택할 결과가 없음: " + src.string();
    return false;
  }
  if (stamp.empty()) stamp = now_stamp();
  if (!backup_one(p, stamp, k->data_file, err)) return false;
  std::error_code ec;
  fs::copy_file(src, p.data() / k->data_file, fs::copy_options::overwrite_existing, ec);
  if (ec) {
    err = "결과를 옮기지 못함: " + (p.data() / k->data_file).string();
    return false;
  }
  // 보고서도 ai/reports/로(train은 세대 보고서 gen-N.md만)
  fs::create_directories(p.reports(), ec);
  if (kind == "train") {
    for (const auto& f : fs::directory_iterator(dir / "reports", ec)) {
      const std::string n = f.path().filename().string();
      if (n.rfind("gen-", 0) == 0 && f.path().extension() == ".md")
        fs::copy_file(f.path(), p.reports() / n, fs::copy_options::overwrite_existing, ec);
    }
  } else if (fs::exists(dir / k->report)) {
    fs::copy_file(dir / k->report, p.reports() / k->report, fs::copy_options::overwrite_existing, ec);
  }
  fs::remove_all(dir, ec);
  return true;
}

std::vector<int> ppo_gens(const Paths& p) {
  std::vector<int> out;
  std::error_code ec;
  const fs::path dir = p.staging("ppo");
  for (const auto& f : fs::directory_iterator(dir, ec)) {
    const std::string n = f.path().filename().string();
    if (n.size() == 11 && n.rfind("gen_", 0) == 0 && f.path().extension() == ".wxn") {
      const int g = std::atoi(n.c_str() + 4);
      if (fs::exists(dir / (n.substr(0, 7) + ".pt"))) out.push_back(g);
    }
  }
  std::sort(out.begin(), out.end());
  return out;
}

bool adopt_ppo(const Paths& p, int gen, std::string& err, std::string stamp) {
  if (locked(p, "ppo")) {
    err = "학습이 돌고 있어 채택할 수 없음(먼저 중지)";
    return false;
  }
  char stem[16];
  std::snprintf(stem, sizeof stem, "gen_%03d", gen);
  const fs::path dir = p.staging("ppo");
  const fs::path wxn = dir / (std::string(stem) + ".wxn"), pt = dir / (std::string(stem) + ".pt");
  if (!fs::exists(wxn) || !fs::exists(pt)) {
    err = "그 세대의 정책이 없음: " + wxn.string();
    return false;
  }
  if (stamp.empty()) stamp = now_stamp();
  if (!backup_one(p, stamp, "policy.wxn", err) || !backup_one(p, stamp, "policy.pt", err)) return false;
  std::error_code ec;
  fs::copy_file(wxn, p.data() / "policy.wxn", fs::copy_options::overwrite_existing, ec);
  if (!ec) fs::copy_file(pt, p.data() / "policy.pt", fs::copy_options::overwrite_existing, ec);
  if (ec) {
    err = "정책을 옮기지 못함: " + (p.data() / "policy.wxn").string();
    return false;
  }
  // 학습 기록도 보고서로(어느 세대를 채택했는지 남긴다)
  fs::create_directories(p.reports(), ec);
  if (fs::exists(dir / "log.md")) {
    std::string log = read_file(dir / "log.md");
    log += "\n채택: " + std::to_string(gen) + "세대(" + stamp + ")\n";
    write_file(p.reports() / "policy_ppo_log.md", log);
  }
  return true;
}

std::vector<std::string> backups(const Paths& p) {
  std::vector<std::string> out;
  std::error_code ec;
  for (const auto& f : fs::directory_iterator(p.backups(), ec))
    if (f.is_directory()) out.push_back(f.path().filename().string());
  std::sort(out.rbegin(), out.rend());
  return out;
}

bool restore(const Paths& p, const std::string& stamp, std::string& err) {
  const fs::path dir = p.backups() / stamp;
  if (stamp.empty() || !fs::is_directory(dir)) {
    err = "백업이 없음: " + dir.string();
    return false;
  }
  std::vector<fs::path> files;
  std::error_code ec;
  for (const auto& f : fs::directory_iterator(dir, ec))
    if (f.is_regular_file()) files.push_back(f.path());
  // 되돌리기 전의 파일도 남긴다(되돌리기를 다시 되돌릴 수 있게)
  const std::string before = now_stamp() + "-before-restore";
  for (const auto& f : files) {
    std::string name = f.filename().string();
    const std::string absent = ".absent";
    const bool gone = name.size() > absent.size() && name.compare(name.size() - absent.size(), absent.size(), absent) == 0;
    if (gone) name.resize(name.size() - absent.size());
    if (!backup_one(p, before, name, err)) return false;
    if (gone) fs::remove(p.data() / name, ec);
    else fs::copy_file(f, p.data() / name, fs::copy_options::overwrite_existing, ec);
    if (ec) {
      err = "되돌리지 못함: " + (p.data() / name).string();
      return false;
    }
  }
  return true;
}

}  // namespace wxjob
