#pragma once
// 판 평가 함수 V 학습(설계 3-4b, A5d). V(판) = 지금 이길 확률 = σ(b + w·특징).
// 셀프 플레이(AI 대 AI)를 두면서 결정마다 판 특징을 모으고, 판이 끝나면 TD(λ)로 학습한다(로그는 남기지 않는다).
// 학습에 쓰지 않은 판(검증 판)으로 학습 전후 승패 예측(로그 손실·정확도)을 잰다
#include <cstdint>
#include <string>
#include <vector>

namespace wxvalue {

struct Options {
  int games = 2000;      // 학습 판 수
  int holdout = 400;     // 검증 판 수(학습 전후로 같은 판)
  double lambda = 0.7;   // TD(λ): 0이면 바로 다음 상태만, 1이면 최종 승패만 본다
  double alpha = 0.05;   // 학습률
  uint64_t seed = 1;
  std::string pool = "AI_";
  std::string deck_list;  // 덱 목록 파일(있으면 pool 대신. 학습 앱이 쓴다)
  std::string out;       // V 파일. 비우면 ai/data/value.json(있으면 이어서 학습)
  std::string report;    // 보고서. 비우면 ai/reports/value.md
  std::string value;     // run_cards·run_branch·run_check_value가 쓰는 V 파일. 비우면 ai/data/value.json. 트리 V(value_tree.json, 3-4c)도 된다
  int horizon = 2;       // run_branch: 갈라진 뒤 이 턴 수가 지나면 V로 비교. run_check_value: 1..이 턴까지 잰다
  bool picks = false;    // run_branch: 행동 선택 대신 카드 고르기 지점만 갈라 본다(A5i)
  bool both = false;     // run_branch: 판마다 행동 선택·카드 고르기 중 하나를 시드로 정해 갈라 본다(picks보다 우선)
  bool vs_end = false;   // run_branch: 후보 평균 대신 「끝내기(안 하기)」 갈래 대비 이득을 모은다(끝내기가 있는 지점만)
  // run: 특징 이름(쉼표로). drop은 가중치 0으로 고정(빼기), nonneg·nonpos는 그 부호로 묶는다(자원 특징 실험)
  std::string drop, nonneg, nonpos;
  // run_branch --picks: 고르기 특징 회귀 합계(종류마다 XᵀX·Xᵀy) 파일(있으면 이어서). 비우면 안 모은다(A5k)
  std::string pick_stats;
  // run_branch: 행동 이득 모델 기록(ai-design 3-6) 파일. 갈라 본 후보마다 (판 특징, 선택지 특징, 이득) 한 줄을 이어 붙인다. 비우면 안 남긴다
  std::string samples;
  // run_states: V 상태 기록 파일(비우면 ai/data/samples/value.wxs), 판·자리마다 상태 every개 중 하나만 남긴다
  std::string states;
  int every = 4;
  std::string policy;  // run_stats: 신경망 정책 파일(.wxn, 두 자리 모두 온도 0). 비우면 손 규칙 AI
};

// 학습한 판 수
int run(const Options& opt);

// 진단(--value-stats): 셀프 플레이 판 끝의 이긴 쪽·진 쪽 특징 평균과, 턴 구간 × 남은 아츠 수별 승률. 둔 판 수
int run_stats(const Options& opt);

// 카드 점수표(A5e): V를 고정하고 셀프 플레이에서 (카드, 행동, 상황)마다 「행동 뒤 V − 행동 때 V」를 모은다.
// out 기본 ai/data/card_values_td.json(있으면 이어서), report 기본 ai/reports/card_values.md. pool이 비면 구축덱 풀
int run_cards(const Options& opt);

// 갈라 보기(A5g): 판마다 AI의 행동 선택 하나를 골라, 같은 시드로 다시 두며 후보마다 갈라 horizon 턴 뒤 V를 비교한다.
// 후보의 이득(그 후보 V − 후보 평균)을 카드 점수표 칸(같은 형식)에 모은다: 쓴 경우만 보는 run_cards와 달리 선택 편향이 없다.
// out 기본 ai/data/card_values.json(AI가 읽는 표)(있으면 이어서), report 기본 ai/reports/branch.md(결정 종류별 후회: 가장 좋은 후보 − 고른 후보)
int run_branch(const Options& opt);

// V 상태 기록(ai-design 3-4c): 셀프 플레이 판의 상태(판 특징, 그 자리 승패)를 states 파일에 이어 쌓는다(트리 V 학습 재료). 둔 판 수
int run_states(const Options& opt);

// V 진단: 갈라 보기 갈래를 판 끝까지 두고 「1..horizon 턴 뒤 V의 순서」가 실제 승패 순서와 맞는지(기준: life_diff 하나).
// 합계 out 기본 ai/data/value_check.json(있으면 이어서, 비교 턴이 같아야 한다), report 기본 ai/reports/value_check.md. 둔 판 수
int run_check_value(const Options& opt);

// 행동 태그(docs/ai-phase-b.md 3-2): 셀프 플레이에서 효과 처리 기록을 고르기에 이어 「이 고르기가 하는 일」을 모은다.
// out 기본 ai/data/action_tags.json(있으면 이어서. AI가 읽는다), report 기본 ai/reports/tags.md. 둔 판 수
int run_tags(const Options& opt);

// 고르기 모델(A5k): --pick-stats 합계 파일들을 더해 리지 회귀(모든 종류 공통 + 종류마다 나머지)를 풀고,
// 카드 점수표 table의 "pick_model"(cells 앞)에 쓴다. report 기본 ai/reports/pick_model.md
bool run_fit_picks(const std::string& table, const std::vector<std::string>& stats, const std::string& report);

}  // namespace wxvalue
