#pragma once
// 판 평가 함수 V 학습(설계 3-4b, A5d). V(판) = 지금 이길 확률 = σ(b + w·특징).
// 셀프 플레이(AI 대 AI)를 두면서 결정마다 판 특징을 모으고, 판이 끝나면 TD(λ)로 학습한다(로그는 남기지 않는다).
// 학습에 쓰지 않은 판(검증 판)으로 학습 전후 승패 예측(로그 손실·정확도)을 잰다
#include <cstdint>
#include <string>

namespace wxvalue {

struct Options {
  int games = 2000;      // 학습 판 수
  int holdout = 400;     // 검증 판 수(학습 전후로 같은 판)
  double lambda = 0.7;   // TD(λ): 0이면 바로 다음 상태만, 1이면 최종 승패만 본다
  double alpha = 0.05;   // 학습률
  uint64_t seed = 1;
  std::string pool = "AI_";
  std::string out;       // V 파일. 비우면 ai/data/value.json(있으면 이어서 학습)
  std::string report;    // 보고서. 비우면 ai/reports/value.md
};

// 학습한 판 수
int run(const Options& opt);

}  // namespace wxvalue
