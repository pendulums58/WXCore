#pragma once
// 신경망 정책 기록(ai-design 3-7): 셀프 플레이에서 판단 자리의 결정마다 (토큰, 고른 선택지 순서, 신경망 log 확률·가치)를,
// 판이 끝나면 이긴 자리와 함께 WXN1 파일에 이어 쌓는다. 학습은 nn/(PyTorch)이 이 파일을 읽는다.
//
// WXN1 형식(리틀 엔디언): "WXN1", u32 토큰 특징 수(WXAI_TOKEN_F), u32 버전(2), 그 뒤 판마다
//   u32 0x454D4147("GAME"), u64 시드, u8 이긴 자리, u32 결정 수, 결정마다
//     u8 자리, u8 요청 종류, u16 최소, u16 최대, u16 토큰 수 T, u16 후보 수 C, u16 고른 수 K, u16 고른 선택지[K](고른 순서),
//     u8 신경망의 답인가, u8 「그만」을 골랐나, f32 가치, u8 차례 수 n, f32 차례별 log 확률[n](신경망의 답일 때만),
//   (버전 1은 고른 선택지 뒤가 f32 log 확률 합, f32 가치, u8 신경망의 답인가. nn/wxnn/data.py는 둘 다 읽는다)
//     u8 종류[T], u32 cid[T], u32 desc[T], u32 aux[T], u8 0이 아닌 특징 수[T], u8 특징 번호[합], f16 값[합]
//   토큰 순서는 wxai_tokens와 같다: [판, 요청, 카드…, 후보 C개, 그만]
#include <cstdint>
#include <string>

namespace wxnn {

struct Options {
  int games = 1000;
  uint64_t seed = 1;
  std::string pool = "AI_";
  std::string deck_list;
  std::string out;     // 비우면 ai/data/samples/nn.wxn1(있으면 이어서)
  std::string report;  // 비우면 안 쓴다
  int every = 1;       // 자리마다 결정 every개 중 하나만(후보가 하나뿐인 결정은 늘 뺀다)
  std::string policy;  // 배우는 신경망(비우면 두 자리 모두 지금 AI로 두고 다 기록한다: 증류)
  float policy_temp = 0;
  // 리그(강화학습, ai-design 3-7): 판마다 시드로 상대를 고른다. rule_frac = 지금 AI, snap_frac = league 파일(한 줄에 .wxn 하나)의
  // 지난 스냅숏, 나머지 = 배우는 신경망끼리. 기록은 배우는 신경망 자리만
  std::string league;
  double rule_frac = 0, snap_frac = 0;
};

// 둔 판 수
int run_record(const Options& opt);

}  // namespace wxnn
