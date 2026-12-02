#pragma once
// AI 학습(설계 docs/ai-design.md 5절, A5 첫 층): 가중치·executor 가산점을 진화 전략(ES)으로 튜닝한다.
// 세대마다: 챔피언을 ± 쌍으로 흔든 후보 → 같은 시드로 챔피언과 대전 → 승률 차로 챔피언을 옮김 → 처음 보는 시드로 검증 → 채택
#include <cstdint>
#include <string>

namespace wxtrain {

struct Options {
  int generations = 1;
  int pairs = 4;           // 후보 쌍 수(후보는 2배)
  int games = 400;         // 후보 하나가 챔피언과 두는 판 수
  int validate = 2000;     // 검증 판 수(학습 덱 풀). 구축덱 풀은 그 절반
  double adopt = 0.52;     // 새 챔피언이 옛 챔피언을 이 승률 이상 이기면 채택
  uint64_t seed = 1;
  std::string pool = "AI_";  // 학습 덱 풀(파일 이름 접두어)
  std::string weights;       // 가중치 파일(읽고 쓴다). 비우면 ai/data/weights.json
  std::string reports;       // 보고서 폴더. 비우면 ai/reports
  bool quiet = false;
};

// 세대를 돌린다. 채택된 세대 수
int run(const Options& opt);

}  // namespace wxtrain
