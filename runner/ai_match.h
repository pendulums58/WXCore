#pragma once
// AI 대전(설계: docs/ai-design.md 4절 러너). 두 자리 모두 wxai가 맡는다. 랜덤 상대는 WXAI_FLAG_RANDOM
#include <cstdint>
#include <functional>
#include <map>
#include <string>
#include <vector>

struct wxai;

namespace wxaimatch {

// executor(ai/executors/<덱>.lua): On 있으면 쓴다, Off 안 쓴다, AB AI 자리(판마다 번갈아)만 쓴다(같은 덱끼리 executor 효과 재기)
enum class Exec { On, Off, AB };

struct Options {
  int games = 100;
  uint64_t seed = 1;
  std::string deck, deck2;  // 비우면 decks/의 모든 덱에서 판마다 고른다. deck만 주면 미러전
  bool ai_vs_ai = false;    // 끄면 AI 대 랜덤(AI 자리는 판마다 번갈아)
  bool built_only = false;  // 덱 풀에서 시험 덱(이름에 「시험」)을 뺀다. 구축덱만
  std::string pool;         // 덱 파일 이름이 이것으로 시작하는 덱만(학습 덱 풀 「AI_」 등)
  Exec exec = Exec::On;
  std::string weights;      // 가중치 파일(비우면 ai/data/weights.json). 규칙 하나씩 끄며 효과 재기 등
  std::string weights_ab;   // AI 자리(판마다 번갈아)만 이 가중치. ai_wins는 그 자리의 승수
  std::string card_values_ab;  // AI 자리만 이 카드 점수표 파일(다른 자리는 --card-values). ai_wins는 그 자리의 승수
  std::string action_model_ab;  // AI 자리만 이 행동 이득 모델 파일(다른 자리는 ai/data/action_model.json). ai_wins는 그 자리의 승수
  // 신경망 정책 파일(.wxn, ai-design 3-7): policy는 판단하는 두 자리 모두, policy_ab는 AI 자리만(ai_wins는 그 자리의 승수). temp 0 = 가장 높은 후보
  std::string policy, policy_ab;
  bool guard_ab = false;  // --guard-ab: AI 자리만 헛수 가드를 켠다(나머지는 WXAI_FLAG_NO_GUARD)
  float policy_temp = 0;
  bool verbose = false;     // 판마다 시드·덱·결과
  bool trace = false;       // 전체 뷰 메시지·응답을 전부 찍는다
};

struct Summary {
  int games = 0, failed = 0;
  int ai_wins = 0;  // AI 대 랜덤: AI가 이긴 판. AI 대 AI: 0번 자리가 이긴 판(Exec::AB면 executor를 쓴 자리)
  uint64_t turns = 0;
  uint64_t requests = 0, rejections = 0;  // AI 자리의 요청 수, 그중 거부된 응답 수(끝내 답한 것 포함)
  double total_ms = 0, max_ms = 0;        // AI 자리의 결정 시간(요청 하나에 대한 wxai_respond 합)
  int skipped_decks = 0;                  // 덱 풀에서 못 읽은 덱
  // 덱별(ai_wins를 세는 자리의 덱) 끝난 판 수·승수. 평균만 보면 몇 덱의 쏠림을 놓친다(ai-phase-b 0-1)
  std::map<std::string, std::pair<int, int>> by_deck;
  // 방어 위기(판단 자리): 상대 어택 페이즈의 행동 선택에서 상대가 칠 수 있는 수(업 상태로 정면이 빈 시그니 + 업 센터 루리그)가 내 라이프보다 많다.
  // end는 그중 「끝」을 고른 수: free = 가리지 않은 사용(아츠·스펠·피스)이 남았다, blocked = 사용이 있지만 모두 가렸다(반복 막기·가드), none = 사용 없음.
  // after_use = 이번 턴에 이미 사용을 한 번 이상 하고 끝, lost = free 중 그 턴에 진 수
  struct Defense {
    int crisis = 0, end = 0, free = 0, blocked = 0, none = 0, after_use = 0, lost = 0;
  } defense;
};

// 갈라 보기(설계 3-4b, A5g). 코어·AI가 결정론이라 같은 시드로 다시 두면 같은 판이 된다.
// points가 있으면 판단 자리의 행동 선택(SELECT_ACTION)마다 기록하고, at >= 0이면 at번째 결정만 pick으로 바꿔 두다가
// horizon 턴이 지나 그 자리가 다음 결정을 할 때(또는 판이 끝나면) 멈추고 그 자리의 판 특징을 x에 남긴다.
// picks면 카드 고르기(SELECT_CARDS 중 AI가 배우는 요청, A5i)도 결정으로 센다: kinds는 고르기 칸 종류, answer는 AI가 고른 핸들
struct Branch {
  struct Point {
    int index = 0, seat = 0, turn = 0;
    uint8_t type = 0;  // WX_REQ_SELECT_ACTION 또는 WX_REQ_SELECT_CARDS
    uint32_t hint = 0, chosen = 0;
    std::vector<float> x;  // 그 결정 때 그 자리의 판 특징
    std::vector<uint8_t> kinds;
    std::vector<uint32_t> cids, handles, answer;
    std::vector<float> pf;  // 카드 고르기 지점: 선택지마다 고르기 특징(wxai_pick_features) 이어 붙임
    std::vector<float> of;  // 선택지마다 선택지 특징(wxai_option_features) 이어 붙임(행동 이득 모델 기록)
  };
  std::vector<Point>* points = nullptr;
  bool picks = false;
  int at = -1;
  uint32_t pick = 0;
  std::vector<uint32_t> pick_answer;  // 카드 고르기 지점이면 pick 대신 이 응답(핸들)
  int horizon = 2;
  // V 진단(--check-value): horizon에서 멈추지 않고 판 끝까지 둔다. 갈라진 뒤 1..horizon 턴마다 갈라진 자리의 판 특징을 xs에
  bool to_end = false;
  std::vector<std::vector<float>> xs;
  // 결과
  bool applied = false, rejected = false, stopped = false, ended = false;
  int seat = 0, winner = 0;
  std::vector<float> x;
};

// 행동 태그(docs/ai-phase-b.md 3-2): 효과 처리 기록(wx_set_trace)을 그 효과가 낸 고르기에 잇는다.
// picks: "desc.힌트.n"(같은 효과가 연달아 낸 같은 힌트 카드 고르기 중 n번째, wxai와 같은 규칙) → 고른 카드에 부른 함수 → 횟수
// options: "desc.값"(선택지 고르기에서 고른 값) → 그 뒤 같은 효과가 부른 함수 → 횟수. UpdatePower는 값의 부호를 붙인다(+/-)
struct TagLog {
  std::map<std::string, std::map<std::string, int>> picks, options;
};

// on_answer: 판단 자리의 응답이 받아들여질 때마다(신경망 기록). seat_policy가 있으면 자리마다 그 신경망 파일 내용(빈 문자열 = 지금 AI)
// 한 판. all_view가 있으면 전체 뷰 메시지를 모은다(결정론 확인). ai_seat은 AI 대 랜덤에서 AI 자리
// seat_weights가 있으면 자리마다 그 가중치 JSON(AI 대 AI, ai_wins는 ai_seat의 승수. 학습이 쓴다)
bool play(uint64_t seed, const std::string& deck0, const std::string& deck1, bool ai_vs_ai, int ai_seat,
          std::string& why, Summary& sum, std::vector<uint8_t>* all_view = nullptr, Exec exec = Exec::On,
          const std::string* seat_weights = nullptr, const std::function<void(int seat, wxai* ai)>* on_decision = nullptr,
          Branch* branch = nullptr, TagLog* tags = nullptr, const std::function<void(int seat, wxai* ai)>* on_answer = nullptr,
          const std::string* seat_policy = nullptr);

// 신경망 정책 파일을 읽어 둔다(다음 play부터). 빈 경로는 끈다. 못 읽으면 false
bool set_policy(const std::string& both, const std::string& ab, float temp, std::string& why);

// ai/data/action_tags.json(행동 태그, 없으면 AI가 힌트 칸만 쓴다)을 다시 읽는다(--learn-tags가 쓴 뒤)
void reload_action_tags();

// --card-values: 카드 점수표 파일(비우면 ai/data/card_values.json). 첫 판 전에 정한다
void set_card_values_path(const std::string& path);

// 덱 풀(덱 파일 이름): prefix로 시작하는 것, built_only면 시험 덱 제외. 못 읽은 덱 수를 skipped에
std::vector<std::string> deck_pool(const std::string& prefix, bool built_only, int* skipped = nullptr);
// 덱 목록 파일(한 줄에 덱 파일 이름 하나, 학습 앱이 쓴다). 못 읽은 덱은 빼고 skipped에
std::vector<std::string> deck_list(const std::string& path, int* skipped = nullptr);

Summary run(const Options& opt);

// 덱 풀(구축덱)의 아츠마다 AI가 읽은 효과 프로필을 markdown 표로 쓴다(사람이 해석을 확인한다). 아츠 수
int arts_report(const std::string& path);

}  // namespace wxaimatch
