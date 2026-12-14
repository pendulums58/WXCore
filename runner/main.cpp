#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <string>
#include <utility>
#include <vector>

#ifdef _WIN32
#include <windows.h>
#include <crtdbg.h>
#ifdef _DEBUG
#include <dbghelp.h>
#pragma comment(lib, "dbghelp.lib")
// assert가 난 자리의 호출 스택(Debug만, 크래시 추적용)
static void print_stack() {
  HANDLE proc = GetCurrentProcess();
  SymInitialize(proc, nullptr, TRUE);
  void* frames[48];
  const USHORT n = CaptureStackBackTrace(1, 48, frames, nullptr);
  alignas(SYMBOL_INFO) char buf[sizeof(SYMBOL_INFO) + 256];
  auto* sym = reinterpret_cast<SYMBOL_INFO*>(buf);
  for (USHORT i = 0; i < n; ++i) {
    sym->SizeOfStruct = sizeof(SYMBOL_INFO);
    sym->MaxNameLen = 255;
    IMAGEHLP_LINE64 line{sizeof line};
    DWORD disp = 0;
    const DWORD64 a = reinterpret_cast<DWORD64>(frames[i]);
    const bool hs = SymFromAddr(proc, a, nullptr, sym);
    const bool hl = SymGetLineFromAddr64(proc, a, &disp, &line);
    std::fprintf(stderr, "  #%u %s %s:%lu\n", i, hs ? sym->Name : "?", hl ? line.FileName : "", hl ? line.LineNumber : 0ul);
  }
}
#endif
#endif

#include "ai_match.h"
#include "card_db.h"
#include "fuzz.h"
#include "job.h"
#include "parallel.h"
#include "train.h"
#include "value.h"
#include "gbdt.h"
#include "card_props.h"
#include "constants.h"
#include "lua_cases.h"
#include "nn.h"
#include "replay.h"
#include "test.h"

// 사용법: wx_runner [이름 일부]  — 인자가 있으면 이름(또는 Lua 파일 이름)에 그 문자열이 든 케이스만
//         wx_runner --replay 파일  — 리플레이를 다시 돌려 같은 판(승자)인지 본다
//         wx_runner --fuzz [판 수] [시작 시드] [--no-undo] [-v] [-t] [--deck 이름] [--deck2 이름]  — 랜덤 AI 대전
//         wx_runner --ai [판 수] [시작 시드] [--vs-ai] [--built] [--pool 접두어] [--no-exec|--exec-ab] [--weights 파일] [--weights-ab 파일] [--card-values 파일] [--card-values-ab 파일] [--action-model-ab 파일] [--policy 파일] [--policy-ab 파일] [--policy-temp T] [-v] [-t] [--deck 이름] [--deck2 이름]  — AI 대 랜덤(AI 대 AI). 덱을 안 주면 모든 덱(--built면 구축덱만)에서
//         wx_runner --train [세대 수] [--pairs 4] [--games 400] [--validate 2000] [--adopt-z 1.64] [--pool AI_] [--weights 파일] [--reports 폴더] [--seed N]  — 학습(ES)
//         wx_runner --learn-value [판 수] [--holdout 400] [--lambda 0.7] [--alpha 0.05] [--pool AI_] [--out 파일] [--report 파일] [--seed N]  — 판 평가 함수 V(TD)
//         wx_runner --learn-cards [판 수] [--pool AI_ | --built] [--out 파일] [--report 파일] [--seed N]  — 카드 점수표(V 고정)
//         wx_runner --branch [판 수] [--horizon 2] [--picks | --both] [--pool AI_ | --built] [--out 파일] [--report 파일] [--seed N] [--pick-stats 파일] [--samples 파일]  — 갈라 보기(판마다 결정 하나를 후보별로 다시 둔다)
//         wx_runner --fit-model 기록.wxs... [--out 파일] [--report 파일] [--trees N] [--depth N] [--lr x] [--min-leaf N]  — 행동 이득 모델(ai-design 3-6): 갈라 보기 --samples 기록으로 GBDT 학습
//         wx_runner --fit-picks 표.json 통계.json... [--report 파일]  — 고르기 모델(A5k): --pick-stats 합계를 더해 회귀하고 표의 "pick_model"에 쓴다
//         wx_runner --learn-tags [판 수] [--pool AI_ | --built] [--out 파일] [--report 파일] [--seed N]  — 행동 태그(효과가 고른 카드에 한 일, ai/data/action_tags.json)
//         wx_runner --value-states [판 수] [--states 파일] [--every 4] [--pool AI_ | --built] [--seed N]  — V 상태 기록(ai-design 3-4c, 기본 ai/data/samples/value.wxs)
//         wx_runner --fit-value 기록.wxs... [--out 파일] [--report 파일] [--linear value.json] [--trees N] [--depth N] [--lr x] [--min-leaf N]  — 트리 V 학습
//         wx_runner --check-value [판 수] [--horizon 3] [--pool AI_ | --built] [--value 파일] [--out 파일] [--report 파일] [--seed N]  — V 진단(갈래를 판 끝까지 두고 V 순서 대 실제 승패)
//         wx_runner --nn-record [판 수] [--out 파일] [--every 1] [--pool AI_ | --built] [--seed N] [--policy 파일 [--policy-temp T] [--league 목록 파일] [--rule-frac 0.3] [--snap-frac 0.2]]  — 신경망 기록(ai-design 3-7, 기본 ai/data/samples/nn.wxn1)
//         --train·--learn-value·--learn-cards·--branch·--learn-tags·--check-value·--value-states는 --deck-list 파일(한 줄에 덱 하나)로 덱 풀을 줄 수 있다. --progress-json: 진행 한 줄 JSON(학습 앱 wx_trainer), --threads N: 대전을 N개 스레드로(결과는 같다)
//         wx_runner --write-constants [경로]  — script/constant.lua의 엔진 블록을 코어 상수로 다시 쓴다(클래스 블록은 build_db.py)
//         wx_runner --write-card-props DB  — 일본어 원문에서 카드 속성(card_props 표: AI·덱 검사가 읽는 비트)을 계산해 그 DB에 쓴다(build_db.py가 부른다)
//         wx_runner --arts-report [경로]  — 구축덱 아츠의 AI 효과 프로필 표(기본 ai/reports/arts_profiles.md)
// 리플레이 파일을 다시 돌린다: 응답이 모두 받아들여지고 기록된 승자와 같으면 0(A5a)
static int run_replay(const char* path) {
  wxtest::Replay r;
  std::string err;
  if (!wxtest::load_replay(path, r, err)) {
    std::printf("리플레이: %s\n", err.c_str());
    return 1;
  }
  wx_duel_options o{};
  o.schema_version = WX_SCHEMA_VERSION;
  o.seed = r.seed;
  o.flags = r.flags;
  o.first_player = 0xFF;
  o.card_reader = wxfuzz::read_real_card;
  o.script_reader = wxfuzz::read_real_script;
  wx_duel* d = nullptr;
  if (wx_create_duel(&o, &d) != WX_OK) {
    std::printf("리플레이: 대전 생성 실패\n");
    return 1;
  }
  for (uint8_t p = 0; p < 2; ++p) {
    const auto& s = r.side[p];
    std::vector<uint16_t> mp(s.main_prints.begin(), s.main_prints.end()), lp(s.lrig_prints.begin(), s.lrig_prints.end());
    wx_add_deck_prints(d, p, s.main.data(), mp.data(), s.main.size(), s.lrig.data(), lp.data(), s.lrig.size());
  }
  wx_start(d);
  size_t i = 0;
  int bad = -1;
  for (;;) {
    const int res = wx_process(d);
    for (uint8_t v = 0; v < 4; ++v) {
      std::vector<uint8_t> buf(wx_get_messages(d, v, nullptr, 0));
      if (!buf.empty()) wx_get_messages(d, v, buf.data(), buf.size());
    }
    if (res != WX_NEED_RESPONSE || i >= r.steps.size()) break;
    const auto& st = r.steps[i];
    if ((st.cancel ? wx_cancel(d) : wx_set_response(d, st.picks.data(), st.picks.size())) != WX_OK) {
      bad = static_cast<int>(i);
      break;
    }
    ++i;
  }
  wx_game_info g{};
  wx_query_game(d, &g);
  wx_destroy_duel(d);
  const int winner = g.ended ? g.winner : -1;
  std::printf("리플레이 %s (%s vs %s): 응답 %zu/%zu, ", r.date.c_str(), r.side[0].deck.c_str(), r.side[1].deck.c_str(), i,
              r.steps.size());
  if (bad >= 0) {
    std::printf("%d번째 응답이 거부됨\n", bad + 1);
    return 1;
  }
  std::printf("승자 %s, 기록 %s → %s\n", winner < 0 ? "없음" : winner == 0 ? "P1" : "P2",
              r.winner < 0 ? "없음" : r.winner == 0 ? "P1" : "P2", winner == r.winner ? "같음" : "다름");
  return winner == r.winner ? 0 : 1;
}

int main(int argc, char** argv) {
#ifdef _WIN32
  SetConsoleOutputCP(CP_UTF8);
#ifdef _DEBUG
  // 헤드리스로 돌 때 assert가 대화창을 띄워 멈추지 않게 stderr로 낸다
  _CrtSetReportMode(_CRT_ASSERT, _CRTDBG_MODE_FILE);
  _CrtSetReportFile(_CRT_ASSERT, _CRTDBG_FILE_STDERR);
  _CrtSetReportMode(_CRT_ERROR, _CRTDBG_MODE_FILE);
  _CrtSetReportFile(_CRT_ERROR, _CRTDBG_FILE_STDERR);
  SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX);
  _CrtSetReportHook([](int, char* msg, int*) -> int {
    std::fprintf(stderr, "%s", msg);
    print_stack();
    return 0;
  });
#endif
#endif
  // --progress-json(어느 자리든): 학습 앱이 읽는 진행 한 줄 JSON을 표준 출력에 낸다(docs/ai-tools.md 1절)
  for (int i = 1; i < argc; ++i)
    if (std::strcmp(argv[i], "--progress-json") == 0) {
      wxjob::set_enabled(true);
      for (int j = i; j + 1 < argc; ++j) argv[j] = argv[j + 1];
      --argc;
      --i;
    }
  // --threads N(어느 자리든): 학습 대전을 N개 스레드로(--train·--learn-value·--learn-cards·--branch·--check-value). 결과는 스레드 수와 상관없이 같다
  for (int i = 1; i + 1 < argc; ++i)
    if (std::strcmp(argv[i], "--threads") == 0) {
      wxpar::set_threads(std::atoi(argv[i + 1]));
      for (int j = i; j + 2 < argc; ++j) argv[j] = argv[j + 2];
      argc -= 2;
      --i;
    }
  if (argc > 2 && std::strcmp(argv[1], "--replay") == 0) return run_replay(argv[2]);
  if (argc > 1 && std::strcmp(argv[1], "--fuzz") == 0) {
    wxfuzz::Options o;
    int pos = 0;
    for (int i = 2; i < argc; ++i) {
      if (std::strcmp(argv[i], "--no-undo") == 0)
        o.undo = false;
      else if (std::strcmp(argv[i], "-v") == 0)
        o.verbose = true;
      else if (std::strcmp(argv[i], "-t") == 0)
        o.trace = o.verbose = true;
      else if (std::strcmp(argv[i], "--deck") == 0 && i + 1 < argc)
        o.deck = argv[++i];
      else if (std::strcmp(argv[i], "--deck2") == 0 && i + 1 < argc)
        o.deck2 = argv[++i];
      else if (pos++ == 0)
        o.games = std::atoi(argv[i]);
      else
        o.seed = std::strtoull(argv[i], nullptr, 10);
    }
    const auto s = wxfuzz::run(o);
    std::printf("fuzz %d판: 실패 %d, 승리 p0 %d / p1 %d, 평균 %.1f턴, 응답 %llu, 되돌리기 %llu\n", s.games, s.failed,
                s.wins[0], s.wins[1], s.games - s.failed ? double(s.turns) / (s.games - s.failed) : 0.0,
                static_cast<unsigned long long>(s.responses), static_cast<unsigned long long>(s.undos));
    return s.failed == 0 ? 0 : 1;
  }
  if (argc > 1 && (std::strcmp(argv[1], "--learn-value") == 0 || std::strcmp(argv[1], "--value-stats") == 0 || std::strcmp(argv[1], "--learn-cards") == 0 ||
                   std::strcmp(argv[1], "--branch") == 0 || std::strcmp(argv[1], "--learn-tags") == 0 || std::strcmp(argv[1], "--check-value") == 0 ||
                   std::strcmp(argv[1], "--value-states") == 0)) {
    const bool cards = std::strcmp(argv[1], "--learn-cards") == 0;
    const bool branch = std::strcmp(argv[1], "--branch") == 0;
    const bool stats = std::strcmp(argv[1], "--value-stats") == 0;
    wxvalue::Options o;
    int pos = 0;
    for (int i = 2; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--holdout" && i + 1 < argc) o.holdout = std::atoi(argv[++i]);
      else if (a == "--lambda" && i + 1 < argc) o.lambda = std::atof(argv[++i]);
      else if (a == "--alpha" && i + 1 < argc) o.alpha = std::atof(argv[++i]);
      else if (a == "--pool" && i + 1 < argc) o.pool = argv[++i];
      else if (a == "--deck-list" && i + 1 < argc) o.deck_list = argv[++i];
      else if (a == "--built") o.pool.clear();
      else if (a == "--horizon" && i + 1 < argc) o.horizon = std::atoi(argv[++i]);
      else if (a == "--picks") o.picks = true;
      else if (a == "--both") o.both = true;
      else if (a == "--vs-end") o.vs_end = true;
      else if (a == "--pick-stats" && i + 1 < argc) o.pick_stats = argv[++i];
      else if (a == "--samples" && i + 1 < argc) o.samples = argv[++i];
      else if (a == "--states" && i + 1 < argc) o.states = argv[++i];
      else if (a == "--every" && i + 1 < argc) o.every = std::atoi(argv[++i]);
      else if (a == "--drop" && i + 1 < argc) o.drop = argv[++i];
      else if (a == "--nonneg" && i + 1 < argc) o.nonneg = argv[++i];
      else if (a == "--nonpos" && i + 1 < argc) o.nonpos = argv[++i];
      else if (a == "--value" && i + 1 < argc) o.value = argv[++i];
      else if (a == "--out" && i + 1 < argc) o.out = argv[++i];
      else if (a == "--report" && i + 1 < argc) o.report = argv[++i];
      else if (a == "--seed" && i + 1 < argc) o.seed = std::strtoull(argv[++i], nullptr, 10);
      else if (a == "--policy" && i + 1 < argc) o.policy = argv[++i];
      else if (pos++ == 0) o.games = std::atoi(argv[i]);
    }
    int n = 0;
    if (stats) n = wxvalue::run_stats(o);
    else if (branch) n = wxvalue::run_branch(o);
    else if (std::strcmp(argv[1], "--learn-tags") == 0) n = wxvalue::run_tags(o);
    else if (std::strcmp(argv[1], "--check-value") == 0) n = wxvalue::run_check_value(o);
    else if (std::strcmp(argv[1], "--value-states") == 0) n = wxvalue::run_states(o);
    else if (cards) n = wxvalue::run_cards(o);
    else n = wxvalue::run(o);
    wxjob::emit(wxjob::Out("end").num("ok", n > 0).num("games", n));
    return 0;
  }
  if (argc > 2 && (std::strcmp(argv[1], "--fit-model") == 0 || std::strcmp(argv[1], "--fit-value") == 0)) {
    const bool value = std::strcmp(argv[1], "--fit-value") == 0;
    wxgbdt::Options o;
    for (int i = 2; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--out" && i + 1 < argc) o.out = argv[++i];
      else if (a == "--report" && i + 1 < argc) o.report = argv[++i];
      else if (a == "--trees" && i + 1 < argc) o.trees = std::atoi(argv[++i]);
      else if (a == "--depth" && i + 1 < argc) o.depth = std::atoi(argv[++i]);
      else if (a == "--lr" && i + 1 < argc) o.lr = std::atof(argv[++i]);
      else if (a == "--min-leaf" && i + 1 < argc) o.min_leaf = std::atoi(argv[++i]);
      else if (a == "--linear" && i + 1 < argc) o.linear = argv[++i];
      else if (a == "--holdout" && i + 1 < argc) o.holdout = std::atoi(argv[++i]);
      else if ((a == "--seed" || a == "--deck-list") && i + 1 < argc) ++i;  // 학습 앱이 모든 종류에 붙인다(쓰지 않음)
      else o.inputs.push_back(a);
    }
    const int n = value ? wxgbdt::run_fit_value(o) : wxgbdt::run_fit(o);
    wxjob::emit(wxjob::Out("end").num("ok", n > 0).num("trees", n));
    return n > 0 ? 0 : 1;
  }
  if (argc > 2 && std::strcmp(argv[1], "--fit-picks") == 0) {
    std::vector<std::string> ins;
    std::string report;
    for (int i = 3; i < argc; ++i) {
      if (std::strcmp(argv[i], "--report") == 0 && i + 1 < argc) report = argv[++i];
      else ins.push_back(argv[i]);
    }
    return wxvalue::run_fit_picks(argv[2], ins, report) ? 0 : 1;
  }
  if (argc > 1 && std::strcmp(argv[1], "--train") == 0) {
    wxtrain::Options o;
    int pos = 0;
    for (int i = 2; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--pairs" && i + 1 < argc) o.pairs = std::atoi(argv[++i]);
      else if (a == "--games" && i + 1 < argc) o.games = std::atoi(argv[++i]);
      else if (a == "--validate" && i + 1 < argc) o.validate = std::atoi(argv[++i]);
      else if (a == "--adopt-z" && i + 1 < argc) o.adopt_z = std::atof(argv[++i]);
      else if (a == "--pool" && i + 1 < argc) o.pool = argv[++i];
      else if (a == "--deck-list" && i + 1 < argc) o.deck_list = argv[++i];
      else if (a == "--weights" && i + 1 < argc) o.weights = argv[++i];
      else if (a == "--reports" && i + 1 < argc) o.reports = argv[++i];
      else if (a == "--seed" && i + 1 < argc) o.seed = std::strtoull(argv[++i], nullptr, 10);
      else if (pos++ == 0) o.generations = std::atoi(argv[i]);
    }
    const int adopted = wxtrain::run(o);
    wxjob::emit(wxjob::Out("end").num("ok", 1).num("adopted", adopted));
    std::printf("학습 %d세대: 채택 %d\n", o.generations, adopted);
    return 0;
  }
  if (argc > 1 && std::strcmp(argv[1], "--nn-record") == 0) {
    wxnn::Options o;
    int pos = 0;
    for (int i = 2; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--out" && i + 1 < argc) o.out = argv[++i];
      else if (a == "--report" && i + 1 < argc) o.report = argv[++i];
      else if (a == "--every" && i + 1 < argc) o.every = std::atoi(argv[++i]);
      else if (a == "--pool" && i + 1 < argc) o.pool = argv[++i];
      else if (a == "--deck-list" && i + 1 < argc) o.deck_list = argv[++i];
      else if (a == "--built") o.pool.clear();
      else if (a == "--seed" && i + 1 < argc) o.seed = std::strtoull(argv[++i], nullptr, 10);
      else if (a == "--policy" && i + 1 < argc) o.policy = argv[++i];
      else if (a == "--policy-temp" && i + 1 < argc) o.policy_temp = static_cast<float>(std::atof(argv[++i]));
      else if (a == "--league" && i + 1 < argc) o.league = argv[++i];
      else if (a == "--rule-frac" && i + 1 < argc) o.rule_frac = std::atof(argv[++i]);
      else if (a == "--snap-frac" && i + 1 < argc) o.snap_frac = std::atof(argv[++i]);
      else if (a == "--threads" && i + 1 < argc) ++i;
      else if (a == "--progress-json") continue;
      else if (pos++ == 0) o.games = std::atoi(argv[i]);
    }
    const int n = wxnn::run_record(o);
    wxjob::emit(wxjob::Out("end").num("ok", n > 0).num("games", n));
    return n > 0 ? 0 : 1;
  }
  if (argc > 2 && std::strcmp(argv[1], "--write-card-props") == 0) {
    std::string err;
    const int n = wxtest::write_card_props(argv[2], err);
    if (n < 0) {
      std::printf("card_props: %s\n", err.c_str());
      return 1;
    }
    std::printf("%s: card_props %d줄\n", argv[2], n);
    return 0;
  }
  if (argc > 1 && std::strcmp(argv[1], "--write-constants") == 0) {
    const std::string path = argc > 2 ? argv[2] : wxtest::data_dir() + "/script/constant.lua";
    std::printf("%s: %s\n", path.c_str(), wxtest::write_constants(path) ? "엔진 상수를 다시 썼다" : "바뀐 것 없음");
    return 0;
  }
  if (argc > 1 && std::strcmp(argv[1], "--arts-report") == 0) {
    const std::string path = argc > 2 ? argv[2] : wxtest::data_dir() + "/ai/reports/arts_profiles.md";
    std::filesystem::create_directories(std::filesystem::path(path).parent_path());
    std::printf("아츠 %d장: %s\n", wxaimatch::arts_report(path), path.c_str());
    return 0;
  }
  if (argc > 1 && std::strcmp(argv[1], "--ai") == 0) {
    wxaimatch::Options o;
    int pos = 0;
    for (int i = 2; i < argc; ++i) {
      if (std::strcmp(argv[i], "--vs-ai") == 0)
        o.ai_vs_ai = true;
      else if (std::strcmp(argv[i], "--built") == 0)
        o.built_only = true;
      else if (std::strcmp(argv[i], "--pool") == 0 && i + 1 < argc)
        o.pool = argv[++i];
      else if (std::strcmp(argv[i], "--weights") == 0 && i + 1 < argc)
        o.weights = argv[++i];
      else if (std::strcmp(argv[i], "--weights-ab") == 0 && i + 1 < argc)
        o.weights_ab = argv[++i];
      else if (std::strcmp(argv[i], "--card-values-ab") == 0 && i + 1 < argc)
        o.card_values_ab = argv[++i];
      else if (std::strcmp(argv[i], "--policy") == 0 && i + 1 < argc)
        o.policy = argv[++i];
      else if (std::strcmp(argv[i], "--policy-ab") == 0 && i + 1 < argc)
        o.policy_ab = argv[++i];
      else if (std::strcmp(argv[i], "--guard-ab") == 0)
        o.guard_ab = true;
      else if (std::strcmp(argv[i], "--policy-temp") == 0 && i + 1 < argc)
        o.policy_temp = static_cast<float>(std::atof(argv[++i]));
      else if (std::strcmp(argv[i], "--action-model-ab") == 0 && i + 1 < argc)
        o.action_model_ab = argv[++i];
      else if (std::strcmp(argv[i], "--card-values") == 0 && i + 1 < argc)
        wxaimatch::set_card_values_path(argv[++i]);
      else if (std::strcmp(argv[i], "--no-exec") == 0)
        o.exec = wxaimatch::Exec::Off;
      else if (std::strcmp(argv[i], "--exec-ab") == 0)
        o.exec = wxaimatch::Exec::AB;
      else if (std::strcmp(argv[i], "-v") == 0)
        o.verbose = true;
      else if (std::strcmp(argv[i], "-t") == 0)
        o.trace = o.verbose = true;
      else if (std::strcmp(argv[i], "--deck") == 0 && i + 1 < argc)
        o.deck = argv[++i];
      else if (std::strcmp(argv[i], "--deck2") == 0 && i + 1 < argc)
        o.deck2 = argv[++i];
      else if (pos++ == 0)
        o.games = std::atoi(argv[i]);
      else
        o.seed = std::strtoull(argv[i], nullptr, 10);
    }
    const auto s = wxaimatch::run(o);
    const int ok = s.games - s.failed;
    if (s.skipped_decks) std::printf("못 읽은 덱 %d개(덱 풀에서 뺌)\n", s.skipped_decks);
    if (s.by_deck.size() > 1) {  // 덱별(승률 낮은 순). 요약 줄은 늘 마지막
      std::vector<std::pair<std::string, std::pair<int, int>>> rows(s.by_deck.begin(), s.by_deck.end());
      std::sort(rows.begin(), rows.end(), [](const auto& x, const auto& y) {
        return x.second.second * y.second.first < y.second.second * x.second.first;
      });
      std::printf("덱별(승수를 세는 자리의 덱):\n");
      for (const auto& [name, e] : rows)
        std::printf("  %-24s %4d판 %5.1f%%\n", name.c_str(), e.first, e.first ? 100.0 * e.second / e.first : 0.0);
    }
    std::printf("ai %d판(%s): 실패 %d, %s %d승(%.1f%%), 평균 %.1f턴, 결정 평균 %.3fms·최대 %.1fms, 요청 %llu·거부 %llu\n",
                s.games, o.ai_vs_ai ? "AI 대 AI" : "AI 대 랜덤", s.failed,
                o.exec == wxaimatch::Exec::AB ? "executor 쪽" : o.guard_ab ? "--guard-ab 쪽" : !o.weights_ab.empty() ? "--weights-ab 쪽" : !o.card_values_ab.empty() || !o.action_model_ab.empty() ? "--card-values-ab·--action-model-ab 쪽" : !o.policy_ab.empty() ? "--policy-ab 쪽" : o.ai_vs_ai ? "0번 자리" : "AI", s.ai_wins,
                ok ? 100.0 * s.ai_wins / ok : 0.0, ok ? double(s.turns) / ok : 0.0,
                s.requests ? s.total_ms / s.requests : 0.0, s.max_ms, static_cast<unsigned long long>(s.requests),
                static_cast<unsigned long long>(s.rejections));
    const auto& d = s.defense;
    if (d.crisis)
      std::printf("방어 위기 %d번(상대 어택 페이즈, 칠 수 있는 수 > 내 라이프) 중 「끝」 %d번: 쓸 수 있는 사용이 남음 %d(그 턴에 짐 %d)·모두 가려짐 %d·사용 없음 %d, 이미 한 번 이상 쓰고 끝 %d\n",
                  d.crisis, d.end, d.free, d.lost, d.blocked, d.none, d.after_use);
    return s.failed == 0 ? 0 : 1;
  }
  const char* filter = argc > 1 ? argv[1] : nullptr;
  int run = 0, failed = 0;
  for (const auto& c : wxtest::registry()) {
    if (filter && !std::strstr(c.name, filter)) continue;
    const int before = wxtest::failures();
    c.fn();
    ++run;
    if (wxtest::failures() != before) {
      ++failed;
      std::printf("FAIL %s  [%s]\n", c.name, c.ref);
    }
  }
  const int load_errors = run_lua_cases(WX_CASES_DIR, filter, run, failed);
  std::printf("%d/%d 케이스 통과\n", run - failed, run);
  return failed == 0 && load_errors == 0 ? 0 : 1;
}
