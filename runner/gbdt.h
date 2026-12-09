// 행동 이득 모델 학습(ai-design 3-6): 갈라 보기 기록(--samples, *.wxs)으로 회귀 트리 앙상블(GBDT)을 학습한다.
// 외부 라이브러리 없이 히스토그램 분할 + 제곱 손실 + 리지. 모델 형식은 ai/src/ai_model.h
#pragma once

#include <string>
#include <vector>

namespace wxgbdt {

struct Options {
  std::vector<std::string> inputs;  // 기록 파일들(머리가 같아야 한다)
  std::string out;                  // 비우면 ai/data/action_model.json
  std::string report;               // 비우면 ai/reports/action_model.md
  int trees = 400;                  // 최대 나무 수(검증 오차가 patience번 안 줄면 멈춘다)
  int depth = 5;
  double lr = 0.05;
  int min_leaf = 100;               // 잎 하나의 최소 줄 수
  double lambda = 10;               // 잎 값 리지
  int bins = 64;                    // 특징마다 나누는 구간 수
  int holdout = 10;                 // 지점 10개 중 1개는 검증(지점 단위로 나눈다)
  int patience = 30;
  std::string linear;               // run_fit_value: 비교할 선형 V(비우면 ai/data/value.json)
};

// 쓴 나무 수(실패면 0, FAIL 줄을 찍는다)
int run_fit(const Options& opt);

// 트리 V(ai-design 3-4c): V 상태 기록(--value-states, 선택지 특징 없음, 값 = 승패)으로 같은 GBDT를 학습한다.
// out 기본 ai/data/value_tree.json, report 기본 ai/reports/value_tree.md(같은 검증 판에서 선형 V와 비교). 쓴 나무 수
int run_fit_value(const Options& opt);

}  // namespace wxgbdt
