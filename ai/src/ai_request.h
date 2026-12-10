#pragma once
// MSG_REQUEST 해석(형식은 wx_api.h)
#include <cstddef>
#include <cstdint>
#include <vector>

#include "wx_api.h"

namespace wxai_impl {

struct Option {
  uint8_t kind = 0;     // SELECT_ACTION: WX_ACT_*
  uint32_t value = 0;   // SELECT_ACTION·SELECT_CARDS 외: 선택지 값
  uint32_t handle = 0;  // 카드(0 = 없음)
  uint16_t zone = 0;    // SELECT_ACTION
  uint32_t effect = 0;  // SELECT_ACTION
  uint32_t desc = 0;
};

// 학습 칸(카드 점수표·연계·갈라 보기 기록)의 카드. 【起】는 능력 문장이 적힌 카드(설명 번호 = cid × 32 + 줄)라
// 키 등 다른 카드가 루리그에 준 【起】은 준 카드로 모인다(사용자 2026-12-10: 루리그 레벨마다 흩어지고 원래 【起】과 섞이던 것).
// 그 밖은 행동의 카드(card_cid, 없으면 0)
inline uint32_t table_cid(const Option& o, uint32_t card_cid) { return o.kind == WX_ACT_ABILITY && o.desc ? o.desc / 32 : card_cid; }

struct Request {
  uint8_t type = 0, player = 0;
  uint32_t hint = 0, min = 0, max = 0;
  std::vector<Option> options;
  bool cancelable = false;
  uint32_t source = 0, source_desc = 0;
  // 카드 고르기: 같은 효과(source_desc)가 연달아 낸 같은 힌트 고르기 중 몇 번째인가(행동 태그 키, wxai가 채운다)
  uint32_t nth = 0;
};

// 메시지 하나(u32 size부터). 길이가 안 맞으면 false
inline bool parse_request(const uint8_t* m, size_t len, Request& r) {
  size_t pos = 0;
  bool bad = false;
  auto get = [&](int bytes) {
    if (pos + bytes > len) {
      bad = true;
      return 0u;
    }
    uint32_t v = 0;
    for (int i = 0; i < bytes; ++i) v |= static_cast<uint32_t>(m[pos++]) << (8 * i);
    return v;
  };
  get(4);
  get(2);
  r.type = static_cast<uint8_t>(get(1));
  r.player = static_cast<uint8_t>(get(1));
  r.hint = get(4);
  r.min = get(4);
  r.max = get(4);
  const uint32_t n = get(2);
  r.options.assign(n, {});
  for (auto& o : r.options) {
    if (r.type == WX_REQ_SELECT_ACTION) {
      o.kind = static_cast<uint8_t>(get(1));
      o.handle = get(4);
      o.zone = static_cast<uint16_t>(get(2));
      o.effect = get(4);
      o.desc = get(4);
    } else if (r.type == WX_REQ_SELECT_CARDS) {
      o.handle = get(4);
    } else {
      o.value = get(4);
      o.handle = get(4);
      o.desc = get(4);
    }
  }
  r.cancelable = get(1) != 0;
  r.source = get(4);
  r.source_desc = get(4);
  return !bad && pos == len;
}

}  // namespace wxai_impl
