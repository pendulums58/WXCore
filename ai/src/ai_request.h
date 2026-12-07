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
