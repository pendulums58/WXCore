#pragma once
// AI 카드 속성 콜백(wxai_options.props_reader)을 CardDb의 card_props로 채운다. 프레임·러너가 같이 쓴다(헤더만)
#include "card_db.h"
#include "wx_ai.h"

namespace wxtest {

// 돌려준 포인터는 같은 스레드의 다음 호출 전까지 유효하다(러너는 스레드마다 DB가 따로다)
inline const wxai_card_props* ai_props(CardDb& db, uint32_t cid) {
  thread_local wxai_card_props out;
  thread_local std::string arts;
  const CardDb::Props& p = db.props(cid);
  out = wxai_card_props{};
  out.flags = p.flags;
  out.down_cost = p.down_cost;
  out.key_leave = p.key_leave;
  for (int i = 0; i < 32; ++i) out.mode_score[i] = p.mode_score[i];
  arts = p.arts;
  out.arts = arts.c_str();
  return &out;
}

}  // namespace wxtest
