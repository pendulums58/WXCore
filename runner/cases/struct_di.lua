-- 디바 구축덱(WXDi-D03~) 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local WS, RS, OPP9, LV4 = 200000, 200001, 101900, 300100

local function base(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(RS, 1000, COLOR_RED, 1)
  t:signi(OPP9, 9000, COLOR_BLUE, 2)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP9, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP9, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
end

-- 메인 페이즈 요청까지: 발동은 「예」, 나머지는 앞에서부터 최소 개수
local function settle(t)
  for _ = 1, 100 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == HINT_MAIN and r.player == 0 then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

case("聖天　ミカエル: 왼쪽·오른쪽에 있으면 중앙 시그니 +3000", "WXDi-D04-013 텍스트", function(t)
  base(t)
  t:put(LV4, 0, "lrig_center")
  t:put(t:no("WXDi-D04-013"), 0, "signi_left")
  local mid = t:put(WS, 0, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(mid) == 4000, "1000 + 3000: " .. t:power(mid))
end)

case("紅天　カグツチ: 내 턴 동안 내 시그니 +2000", "WXDi-D03-015 텍스트", function(t)
  base(t)
  t:put(LV4, 0, "lrig_center")
  t:put(t:no("WXDi-D03-015"), 0, "signi_left")
  local mid = t:put(WS, 0, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(mid) == 3000, "1000 + 2000: " .. t:power(mid))
end)

for _, v in ipairs{{"No Limit 3체", true}, {"팀이 아니면", false}} do
  case("轟音の炎球: ＜No Limit＞ 루리그 3체면 10000 이하까지(" .. v[1] .. ")", "WXDi-D03-021 텍스트", function(t)
    base(t)
    if v[2] then
      t:put(t:no("WXDi-D03-001"), 0, "lrig_center")
      t:put(t:no("WXDi-D03-005"), 0, "lrig_assist_left")
      t:put(t:no("WXDi-D03-008"), 0, "lrig_assist_right")
    else
      t:put(LV4, 0, "lrig_center")
    end
    local x = t:put(OPP9, 1, "signi_left")
    local sp = t:put(t:no("WXDi-D03-021"), 0, "hand")
    t:put(RS, 0, "ena")
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:answer(t:action(ACT_USE, sp)))
    t:expect(settle(t), "메인 복귀")
    t:expect(t:is_in(x, 1, "signi_left") ~= v[2], "파워 9000 바니시 " .. tostring(v[2]))
  end)
end

for _, v in ipairs{{"DIAGRAM 3체", true, -8000}, {"팀이 아니면", false, -6000}} do
  case("ダウナー・サウンド: ＜DIAGRAM＞ 루리그 3체면 －8000(" .. v[1] .. ")", "WXDi-D06-021 텍스트", function(t)
    base(t)
    if v[2] then
      t:put(t:no("WXDi-D06-001"), 0, "lrig_center")
      t:put(t:no("WXDi-D06-005"), 0, "lrig_assist_left")
      t:put(t:no("WXDi-D06-008"), 0, "lrig_assist_right")
    else
      t:put(LV4, 0, "lrig_center")
    end
    local BIG = 102000
    t:signi(BIG, 20000, COLOR_RED, 3)
    local x = t:put(BIG, 1, "signi_left")
    local sp = t:put(t:no("WXDi-D06-021"), 0, "hand")
    t:signi(200009, 1000, COLOR_BLACK, 1)
    t:put(200009, 0, "ena")
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:answer(t:action(ACT_USE, sp)))
    t:expect(settle(t), "메인 복귀")
    t:expect(t:power(x) == 20000 + v[3], "파워 " .. t:power(x))
  end)
end

case("蒼魔　スクリュー・カーミラ: 상대 시그니가 없어도 덱 위 2장을 트래시에", "WXDi-D05-014 FAQ 2", function(t)
  base(t)
  t:put(LV4, 0, "lrig_center")
  local s = t:put(t:no("WXDi-D05-014"), 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, s)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(0, "trash") == 2, "트래시 " .. t:count(0, "trash"))
end)
