// AI 학습 앱의 화면 없는 부품(trainer/job.h): 러너 진행 JSON, 세대 단위 이어 하기, 채택·백업·되돌리기, 잠금, 스레드 실행기
#include <algorithm>
#include <filesystem>
#include <fstream>
#include <sstream>

#ifdef _WIN32
#define NOMINMAX
#include <windows.h>
#endif

#include "job.h"
#include "parallel.h"
#include "test.h"

namespace {

namespace fs = std::filesystem;

std::string read_all(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  std::stringstream ss;
  ss << f.rdbuf();
  return ss.str();
}

void write_all(const fs::path& p, const std::string& s) {
  fs::create_directories(p.parent_path());
  std::ofstream(p, std::ios::binary) << s;
}

bool has_arg(const std::vector<std::string>& a, const std::string& k, const std::string& v) {
  for (size_t i = 0; i + 1 < a.size(); ++i)
    if (a[i] == k && a[i + 1] == v) return true;
  return false;
}

wxjob::Paths temp_root(const char* name) {
  wxjob::Paths p;
  p.root = fs::temp_directory_path() / name;
  std::error_code ec;
  fs::remove_all(p.root, ec);
  fs::create_directories(p.data());
  return p;
}

uint32_t self_pid() {
#ifdef _WIN32
  return GetCurrentProcessId();
#else
  return 1;
#endif
}

}  // namespace

TEST_CASE("trainer: 러너 진행 한 줄 JSON을 쓰고 읽는다", "docs/ai-tools.md 1절(진행 JSON)") {
  const std::string line = wxjob::Out("progress").str("stage", "후보 쌍 1/4 \"따옴표\"").num("done", 12).num("total", 3200).num("rate", 0.5625).line();
  wxjob::Line l;
  CHECK(wxjob::parse_line(line, l));
  CHECK(l.type == "progress");
  CHECK(l.str("stage") == "후보 쌍 1/4 \"따옴표\"");
  CHECK(l.num("done") == 12 && l.num("total") == 3200 && l.num("rate") == 0.5625);
  CHECK(l.num("없는 키", -1) == -1);
  // 러너의 보통 로그 줄, wx 없는 객체, 배열은 진행 줄이 아니다
  CHECK(!wxjob::parse_line("세대 3: 검증 52.0% ±1.1 채택", l));
  CHECK(!wxjob::parse_line("{\"done\": 3}", l));
  CHECK(!wxjob::parse_line("{\"wx\":\"gen\",\"x\":[1,2]}", l));
  CHECK(wxjob::parse_line("  {\"wx\":\"gen\", \"adopted\": true, \"lower\": -0.25}\r", l));
  CHECK(l.num("adopted") == 1 && l.num("lower") == -0.25);
}

TEST_CASE("trainer: 가중치 학습은 결과 파일의 세대로 이어 한다", "docs/ai-tools.md 1절(이어 하기, 세대 단위)") {
  const wxjob::Paths p = temp_root("wx_trainer_case_train");
  write_all(p.data() / "weights.json", "{\n  \"generation\": 14,\n  \"weights\": {\"a\": 1}\n}\n");
  wxjob::Job j;
  j.kind = "train";
  j.units = 10;
  j.opt["pairs"] = 2;
  j.decks = {"AI_Tama", "AI_Umr"};
  std::string err;
  CHECK(wxjob::start_job(p, j, false, err));
  CHECK(j.start_gen == 14);
  CHECK(wxjob::units_done(p, j) == 0);
  auto a = wxjob::runner_args(p, j);
  CHECK(!a.empty() && a[0] == "--train" && a[1] == "10");
  CHECK(has_arg(a, "--pairs", "2") && has_arg(a, "--weights", (p.staging("train") / "weights.json").string()));
  CHECK(has_arg(a, "--deck-list", (p.staging("train") / "decks.txt").string()));
  CHECK(read_all(p.staging("train") / "decks.txt") == "AI_Tama\nAI_Umr\n");
  // 러너가 세대 3개를 끝내고 멈췄다: 남은 7세대만
  write_all(p.staging("train") / "weights.json", "{\n  \"generation\": 17,\n  \"weights\": {\"a\": 2}\n}\n");
  wxjob::Job k;
  CHECK(wxjob::load_job(p, "train", k, err));
  CHECK(k.start_gen == 14 && k.units == 10 && k.decks.size() == 2 && k.opt["pairs"] == 2);
  CHECK(wxjob::units_done(p, k) == 3);
  a = wxjob::runner_args(p, k);
  CHECK(!a.empty() && a[1] == "7");
  write_all(p.staging("train") / "weights.json", "{\"generation\": 24}");
  CHECK(wxjob::runner_args(p, k).empty());
  // 처음부터: 지금 결과 파일을 복사하지 않는다
  CHECK(wxjob::start_job(p, j, true, err));
  CHECK(j.start_gen == 0 && !fs::exists(p.staging("train") / "weights.json"));
  fs::remove_all(p.root);
}

TEST_CASE("trainer: V·갈라 보기는 묶음 하나가 한 세대", "docs/ai-tools.md 1절(이어 하기, 세대 단위)") {
  const wxjob::Paths p = temp_root("wx_trainer_case_value");
  wxjob::Job j;
  j.kind = "value";
  j.units = 3;
  j.opt["games"] = 500;
  j.decks = {"AI_Tama"};
  std::string err;
  CHECK(wxjob::start_job(p, j, false, err));
  auto a = wxjob::runner_args(p, j);
  CHECK(!a.empty() && a[0] == "--learn-value" && a[1] == "500");
  CHECK(has_arg(a, "--out", (p.staging("value") / "value.json").string()));
  CHECK(wxjob::finish_run(p, j, err) && wxjob::finish_run(p, j, err));
  wxjob::Job k;
  CHECK(wxjob::load_job(p, "value", k, err) && k.done_units == 2 && wxjob::units_done(p, k) == 2);
  CHECK(!wxjob::runner_args(p, k).empty());
  CHECK(wxjob::finish_run(p, k, err) && wxjob::runner_args(p, k).empty());
  // 갈라 보기는 채택된 V를 읽고 staging의 카드 점수표에 쓴다
  wxjob::Job b;
  b.kind = "branch";
  b.units = 1;
  b.opt["picks"] = 1;
  CHECK(wxjob::start_job(p, b, false, err));
  a = wxjob::runner_args(p, b);
  CHECK(!a.empty() && a[0] == "--branch");
  CHECK(has_arg(a, "--value", (p.data() / "value.json").string()));
  CHECK(has_arg(a, "--out", (p.staging("branch") / "card_values.json").string()));
  CHECK(std::find(a.begin(), a.end(), "--picks") != a.end() && std::find(a.begin(), a.end(), "--vs-end") == a.end());
  b.opt["picks"] = 2;  // 둘 다
  a = wxjob::runner_args(p, b);
  CHECK(std::find(a.begin(), a.end(), "--both") != a.end() && std::find(a.begin(), a.end(), "--picks") == a.end());
  // 행동 태그는 staging의 action_tags.json에 쓰고, 채택하면 ai/data/로(AI가 읽는다)
  wxjob::Job t;
  t.kind = "tags";
  t.units = 1;
  t.opt["games"] = 300;
  CHECK(wxjob::start_job(p, t, false, err));
  a = wxjob::runner_args(p, t);
  CHECK(!a.empty() && a[0] == "--learn-tags" && a[1] == "300");
  CHECK(has_arg(a, "--out", (p.staging("tags") / "action_tags.json").string()));
  CHECK(has_arg(a, "--report", (p.staging("tags") / "tags.md").string()));
  // V 진단은 채택된 V를 읽고 staging에 합계·보고서를 쓴다
  wxjob::Job v;
  v.kind = "vcheck";
  v.units = 1;
  v.opt["games"] = 200;
  v.opt["horizon"] = 4;
  CHECK(wxjob::start_job(p, v, false, err));
  a = wxjob::runner_args(p, v);
  CHECK(!a.empty() && a[0] == "--check-value" && a[1] == "200" && has_arg(a, "--horizon", "4"));
  CHECK(has_arg(a, "--value", (p.data() / "value.json").string()));
  CHECK(has_arg(a, "--out", (p.staging("vcheck") / "value_check.json").string()));
  CHECK(has_arg(a, "--report", (p.staging("vcheck") / "value_check.md").string()));
  // 트리 V 쓰기: 갈라 보기·V 진단의 --value가 value_tree.json
  v.opt["vtree"] = 1;
  CHECK(has_arg(wxjob::runner_args(p, v), "--value", (p.data() / "value_tree.json").string()));
  // V 상태 기록은 ai/data/samples/value.wxs에 바로 쌓고 채택할 결과가 없다. 트리 V는 그 기록으로 학습한다(ai-design 3-4c)
  wxjob::Job vs;
  vs.kind = "vstates";
  vs.units = 2;
  vs.opt["games"] = 300;
  vs.opt["every"] = 3;
  CHECK(wxjob::start_job(p, vs, false, err));
  a = wxjob::runner_args(p, vs);
  CHECK(!a.empty() && a[0] == "--value-states" && a[1] == "300" && has_arg(a, "--every", "3"));
  CHECK(has_arg(a, "--states", (p.data() / "samples" / "value.wxs").string()));
  CHECK(!wxjob::adopt(p, "vstates", err));
  wxjob::Job vt;
  vt.kind = "vtree";
  vt.units = 1;
  CHECK(wxjob::start_job(p, vt, false, err));
  a = wxjob::runner_args(p, vt);
  CHECK(!a.empty() && a[0] == "--fit-value" && a[1] == (p.data() / "samples" / "value.wxs").string());
  CHECK(has_arg(a, "--out", (p.staging("vtree") / "value_tree.json").string()));
  // 갈라 보기는 채택과 상관없이 행동 이득 기록을 ai/data/samples/에 쌓고, 행동 이득 모델은 그 기록으로 학습해 staging에 쓴다(ai-design 3-6)
  CHECK(has_arg(wxjob::runner_args(p, b), "--samples", (p.data() / "samples" / "branch.wxs").string()));
  wxjob::Job m;
  m.kind = "model";
  m.units = 1;
  m.opt["trees"] = 300;
  CHECK(wxjob::start_job(p, m, false, err));
  a = wxjob::runner_args(p, m);
  CHECK(a.size() > 1 && a[0] == "--fit-model" && a[1] == (p.data() / "samples" / "branch.wxs").string());
  CHECK(has_arg(a, "--out", (p.staging("model") / "action_model.json").string()));
  CHECK(has_arg(a, "--report", (p.staging("model") / "action_model.md").string()));
  CHECK(has_arg(a, "--trees", "300"));
  fs::remove_all(p.root);
}

TEST_CASE("trainer: 채택하면 백업하고 옮기며, 되돌리기로 돌아간다", "docs/ai-tools.md 1절(안전장치)") {
  const wxjob::Paths p = temp_root("wx_trainer_case_adopt");
  write_all(p.data() / "value.json", "old");
  write_all(p.staging("value") / "value.json", "new");
  write_all(p.staging("value") / "value.md", "# report");
  std::string err;
  CHECK(wxjob::adopt(p, "value", err, "2000-01-01_100000"));
  CHECK(read_all(p.data() / "value.json") == "new");
  CHECK(read_all(p.backups() / "2000-01-01_100000" / "value.json") == "old");
  CHECK(read_all(p.reports() / "value.md") == "# report");
  CHECK(!fs::exists(p.staging("value")));
  CHECK(!wxjob::adopt(p, "value", err));  // 채택할 것이 없다
  // 되돌리기: 백업 파일로, 되돌리기 전 파일도 남긴다
  CHECK(wxjob::restore(p, "2000-01-01_100000", err));
  CHECK(read_all(p.data() / "value.json") == "old");
  const auto bs = wxjob::backups(p);
  CHECK(bs.size() == 2 && bs[0].find("before-restore") != std::string::npos);
  CHECK(bs.size() == 2 && read_all(p.backups() / bs[0] / "value.json") == "new");
  // 전에 없던 파일을 채택했다가 되돌리면 지운다
  write_all(p.staging("branch") / "card_values.json", "{}");
  CHECK(wxjob::adopt(p, "branch", err, "2000-01-01_110000"));
  CHECK(fs::exists(p.backups() / "2000-01-01_110000" / "card_values.json.absent"));
  CHECK(wxjob::restore(p, "2000-01-01_110000", err));
  CHECK(!fs::exists(p.data() / "card_values.json"));
  fs::remove_all(p.root);
}

TEST_CASE("trainer: 신경망 PPO는 python으로 nn/ppo.py를 띄우고, state.json의 세대로 이어 하며, 평가한 세대를 골라 채택한다", "docs/ai-tools.md 1절(신경망 PPO)") {
  const wxjob::Paths p = temp_root("wx_trainer_case_ppo");
  write_all(p.data() / "policy.wxn", "old wxn");
  write_all(p.data() / "policy.pt", "old pt");
  wxjob::Job j;
  j.kind = "ppo";
  j.units = 20;
  j.opt["games"] = 300;
  j.opt["eval_every"] = 5;
  j.decks = {"AI_a"};
  std::string err;
  CHECK(wxjob::start_job(p, j, false, err));
  CHECK(!fs::exists(p.staging("ppo") / "policy.wxn"));  // 채택본을 staging에 복사하지 않는다(ppo.py가 policy.pt에서 시작)
  CHECK(wxjob::program(p, j) == "python");               // nn/.venv가 없으면 PATH의 python
  CHECK(wxjob::program(p, wxjob::Job{"value"}).empty());  // 다른 종류는 러너
  auto a = wxjob::runner_args(p, j);
  CHECK(!a.empty() && a[0] == (p.root / "nn" / "ppo.py").string());
  CHECK(has_arg(a, "--gens", "20") && has_arg(a, "--games", "300") && has_arg(a, "--eval-every", "5"));
  CHECK(has_arg(a, "--base", (p.data() / "policy.wxn").string()) && has_arg(a, "--init", (p.data() / "policy.pt").string()));
  CHECK(std::find(a.begin(), a.end(), "--progress-json") != a.end());
  // 끝낸 세대는 ppo.py의 state.json에서(첫 "gen")
  write_all(p.staging("ppo") / "state.json", "{\n \"gen\": 7,\n \"snaps\": [],\n \"log\": [{\"gen\": 1}]\n}");
  CHECK(wxjob::units_done(p, j) == 7);
  CHECK(wxjob::finish_run(p, j, err) && wxjob::units_done(p, j) == 7);  // 세지 않는다
  write_all(p.staging("ppo") / "state.json", "{\"gen\": 20}");
  CHECK(wxjob::runner_args(p, j).empty());  // 목표 세대까지 끝
  // 평가한 세대: .wxn과 .pt가 다 있는 것만
  write_all(p.staging("ppo") / "gen_005.wxn", "g5 wxn");
  write_all(p.staging("ppo") / "gen_005.pt", "g5 pt");
  write_all(p.staging("ppo") / "gen_010.wxn", "g10 wxn");
  write_all(p.staging("ppo") / "log.md", "# PPO");
  const auto gens = wxjob::ppo_gens(p);
  CHECK(gens.size() == 1 && gens[0] == 5);
  CHECK(!wxjob::adopt_ppo(p, 10, err));  // .pt가 없다
  CHECK(wxjob::adopt_ppo(p, 5, err, "2000-01-01_120000"));
  CHECK(read_all(p.data() / "policy.wxn") == "g5 wxn" && read_all(p.data() / "policy.pt") == "g5 pt");
  CHECK(read_all(p.backups() / "2000-01-01_120000" / "policy.wxn") == "old wxn");
  CHECK(read_all(p.backups() / "2000-01-01_120000" / "policy.pt") == "old pt");
  CHECK(fs::exists(p.staging("ppo") / "gen_005.wxn"));  // staging은 남는다(계속 배울 수 있게)
  CHECK(read_all(p.reports() / "policy_ppo_log.md").find("채택: 5세대") != std::string::npos);
  fs::remove_all(p.root);
}

TEST_CASE("trainer: 같은 데이터 파일을 쓰는 학습은 한 번에 하나", "docs/ai-tools.md 1절(안전장치)") {
  const wxjob::Paths p = temp_root("wx_trainer_case_lock");
  const uint32_t me = self_pid();
  uint32_t holder = 0;
  CHECK(wxjob::lock(p, "train", me));
  CHECK(wxjob::locked(p, "train", &holder) && holder == me);
  CHECK(!wxjob::lock(p, "train", me + 4, &holder) && holder == me);  // 다른 학습
  CHECK(!wxjob::locked(p, "value"));                                   // 다른 데이터 파일은 상관없다
  wxjob::Job j;
  j.kind = "train";
  std::string err;
  CHECK(!wxjob::start_job(p, j, false, err));
  write_all(p.staging("train") / "weights.json", "{}");
  CHECK(!wxjob::adopt(p, "train", err));  // 도는 동안 채택하지 않는다
  wxjob::unlock(p, "train");
  CHECK(!wxjob::locked(p, "train"));
  // 죽은 프로세스의 잠금은 넘겨받는다
  write_all(p.lock("value"), "4294967280\n");
  CHECK(!wxjob::locked(p, "value"));
  CHECK(wxjob::lock(p, "value", me));
  wxjob::unlock(p, "value");
  fs::remove_all(p.root);
}

TEST_CASE("trainer: 스레드 실행기는 모든 판을 한 번씩 두고 끝까지 기다린다", "docs/ai-tools.md 1절(스레드 수)") {
  wxpar::set_threads(4);
  std::vector<int> hit(1000, 0);
  for (int round = 0; round < 3; ++round) wxpar::run(static_cast<int>(hit.size()), [&](int i) { ++hit[static_cast<size_t>(i)]; });
  wxpar::set_threads(1);
  CHECK(std::all_of(hit.begin(), hit.end(), [](int h) { return h == 3; }));
  // 스레드 수는 러너 인자로(1이면 붙이지 않는다)
  const wxjob::Paths p = temp_root("wx_trainer_case_threads");
  wxjob::Job j;
  j.kind = "value";
  j.units = 1;
  j.opt["threads"] = 6;
  std::string err;
  CHECK(wxjob::start_job(p, j, true, err));
  CHECK(has_arg(wxjob::runner_args(p, j), "--threads", "6"));
  j.opt["threads"] = 1;
  const auto a = wxjob::runner_args(p, j);
  CHECK(std::find(a.begin(), a.end(), "--threads") == a.end());
  fs::remove_all(p.root);
}
