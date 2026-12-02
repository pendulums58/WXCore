-- WXEX1 카드 스크립트 케이스. 근거는 카드 텍스트·FAQ(cards.json)

local WS, OPP, LV4 = 200000, 101000, 300100

local function base(t, types)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV4, 4, 11, types or {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  return t:put(LV4, 0, "lrig_center")
end

case("壁面の芸当 グラフィ: 라이프 버스트의 에나 차지로 ＜美巧＞가 놓이면 상대 시그니를 패로", "WXEX1-43 라이프 버스트, AI 대전 seed 5592", function(t)
  base(t)
  local o = t:put(OPP, 1, "signi_center")
  local top = t:put(t:no("WXEX1-43"), 0, "main_deck")
  t:put(t:no("WXEX1-43"), 0, "life_cloth")
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_ATTACK_SIGNI) and t:answer())
  t:expect(t:wait(HINT_ATTACK_LRIG) and t:answer(t:center(1)))
  t:step()
  for _ = 1, 10 do
    local r = t:request()
    if not r or r.hint == HINT_LIFEBURST then break end
    t:expect(t:answer(table.unpack(r.options, 1, r.min)))
    t:step()
  end
  t:expect(t:wait(HINT_LIFEBURST) and t:answer(1))
  t:expect(t:wait(HINT_TARGET) and t:answer(o))
  t:step()
  t:expect(t:is_in(top, 0, "ena"), "덱 위 グラフィ가 에나로")
  t:expect(t:is_in(o, 1, "hand"), "상대 시그니가 패로")
end)

case("コードアンチ ナイトゴン: 레벨이 다른 ＜古代兵器＞ 4장을 고를 수 없으면 묻지 않고 뽑지도 않는다", "WXEX1-47 【出】, AI 대전 seed 933", function(t)
  base(t, {"ウムル"})  -- 한정 조건 ウムル
  for _ = 1, 4 do t:put(t:no("WXEX1-47"), 0, "trash") end
  local h = t:put(t:no("WXEX1-47"), 0, "hand")
  local hand = t:count(0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, h, "signi_left")))
  t:expect(t:wait(HINT_MAIN), "고를 수 없는 선택 요청 없이 메인으로")
  t:expect(t:count(0, "hand") == hand - 1, "뽑지 않는다")
  t:expect(t:count(0, "trash") == 4, "트래시 그대로")
end)
