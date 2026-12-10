-- 번외(PR-Di·SPDi) 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local WS, RS, US, OPP, BIG, LV4 = 200000, 200001, 200002, 101000, 102000, 300100

local function base(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(RS, 1000, COLOR_RED, 1)
  t:signi(US, 1000, COLOR_BLUE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(BIG, 15000, COLOR_RED, 4)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  t:put(LV4, 0, "lrig_center")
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

local function main(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

case("ドロー・エンハンス: 2장 뽑는다", "PR-Di033", function(t)
  base(t)
  local arts = t:put(t:no("PR-Di033"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, arts)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(0, "hand") == 2, "패 " .. t:count(0, "hand"))
end)

case("断炎轢断: 상대 라이프 클로스 1장 크러시", "SPDi37-15", function(t)
  base(t)
  local arts = t:put(t:no("SPDi37-15"), 0, "lrig_deck")
  t:put(RS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, arts)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(1, "life_cloth") == 4, "라이프 " .. t:count(1, "life_cloth"))
end)

for _, v in ipairs{{"3색", {WS, RS, US}, true}, {"1색", {WS, WS, WS}, false}} do
  case("羅原　Ｇｅ: 코스트로 낸 카드의 색이 3종류 이상이면 12000 이상 바니시(" .. v[1] .. ")", "SPDi01-24 FAQ 2", function(t)
    base(t)
    local ge = t:put(t:no("SPDi01-24"), 0, "hand")
    local big = t:put(BIG, 1, "signi_left")
    for _, cid in ipairs(v[2]) do t:put(cid, 0, "ena") end
    main(t)
    t:expect(t:answer(t:action(ACT_PLAY, ge)))
    t:expect(settle(t), "메인 복귀")
    t:expect(t:count(0, "ena") == 0, "코스트 3장")
    t:expect(t:is_in(big, 1, "signi_left") ~= v[3], "바니시 " .. tostring(v[3]))
  end)
end

case("RANDOM BAD: 팀이 아니면 1장 뽑고 상대는 패 1장을 버린다", "SPDi01-47 FAQ 1", function(t)
  base(t)
  local sp = t:put(t:no("SPDi01-47"), 0, "hand")
  t:put(US, 0, "ena")
  t:put(OPP, 1, "hand")
  t:put(OPP, 1, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(0, "hand") == 1, "내 패 " .. t:count(0, "hand"))
  t:expect(t:count(1, "hand") == 1, "상대 패 " .. t:count(1, "hand"))
end)

case("ウィーアー　WIXOSS！: 상대가 악수하면 서로 3장, 안 하면 나만 1장 + 에나 차지", "PR-Di007", function(t)
  base(t)
  -- 피스는 루리그 3체일 때 쓴다
  t:put(LV4, 0, "lrig_assist_left")
  t:put(LV4, 0, "lrig_assist_right")
  local pc = t:put(t:no("PR-Di007"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, pc)))
  t:expect(settle(t), "메인 복귀")  -- 상대의 「예」(악수)
  t:expect(t:count(0, "hand") == 3 and t:count(1, "hand") == 3, "패 " .. t:count(0, "hand") .. "/" .. t:count(1, "hand"))
end)
