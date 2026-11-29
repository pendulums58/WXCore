-- 양면 카드: 체크 존에서 뒤집는 피스·스펠, 夢限 -Q-/-A-. 근거는 카드별 FAQ(cards.json)·rule_240419

local OPP, MID = 101000, 101500
local LV3, LV2, A1, A2, TAMA3 = 300300, 300301, 300302, 300303, 300304

-- 센터는 레벨 3 ＜ウムル＞(白)(TAMA3이면 ＜タマ＞), 어시스트 2체(피스는 루리그가 3체일 때)
local function base(t, center)
  t:start{db = true, seed = 1}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(MID, 9000, COLOR_RED, 3)
  t:lrig(LV3, 3, 8, {"ウムル"}, COLOR_WHITE)
  t:lrig(LV2, 2, 5, {"ウムル"}, COLOR_WHITE)
  t:lrig(A1, 1, 1, {"アン"}, COLOR_WHITE)
  t:lrig(TAMA3, 3, 8, {"タマ"}, COLOR_WHITE)
  t:lrig(A2, 1, 1, {"イオナ"}, COLOR_BLACK)
  t:fill(OPP, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(OPP, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV3, 1, "lrig_center")
  t:put(A1, 0, "lrig_assist_left")
  t:put(A2, 0, "lrig_assist_right")
  return t:put(center or LV3, 0, "lrig_center")
end

local function main(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- HINT_MAIN이 올 때까지 다른 요청은 첫 선택지로
local function to_main(t)
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r then return false end
    if r.hint == HINT_MAIN then return true end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
  end
  return false
end

case("NEXT GATE: 뒤집어 《扉の俯瞰者　ウトゥルス》로 코스트 없이 그로우. 【出】으로 아래 1장을 루리그 트래시에, 상대 시그니 제외", "WXDi-P16-001A, WXDi-P16-001B FAQ 1", function(t)
  local c = base(t)
  local gate = t:put(t:no("WXDi-P16-001A"), 0, "lrig_deck")
  local x = t:put(MID, 1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, gate)))
  t:expect(to_main(t))
  t:expect(t:is_in(gate, 0, "lrig_center") and t:cid(gate) == t:no("WXDi-P16-001B"), "뒤집혀 센터 루리그로")
  t:expect(t:level(gate) == 4)
  t:expect(t:is_in(c, 0, "lrig_trash"), "아래 카드 1장을 루리그 트래시에")
  t:expect(t:is_in(x, 1, "exclude"))
end)

case("NEXT GATE: 그로우 조건(레벨 3)을 못 채우거나 이미 그로우했으면 사용이 끝난 피스로 제외(앞면)", "WXDi-P16-001A FAQ 2", function(t)
  for _, lv2 in ipairs{true, false} do
    -- 레벨 2 센터 / 이 턴 그로우 페이즈에 레벨 2 → 3으로 그로우했다
    base(t, LV2)
    local gate = t:put(t:no("WXDi-P16-001A"), 0, "lrig_deck")
    if lv2 then
      main(t)
    else
      local nxt = t:put(LV3, 0, "lrig_deck")
      t:begin(0, PHASE_GROW)
      t:expect(t:wait(HINT_GROW) and t:answer(nxt))
      t:expect(t:wait(HINT_MAIN) and t:level(t:center(0)) == 3, "그로우했다")
    end
    t:expect(t:answer(t:action(ACT_USE, gate)))
    t:expect(to_main(t))
    t:expect(t:is_in(gate, 0, "exclude") and t:cid(gate) == t:no("WXDi-P16-001A"), "앞면 피스로 제외")
  end
end)

case("UNKNOWN: 뒤집어 《UNKNOWN-CODE-RU-》로 장에. 장을 떠나면 대신 제외되고 앞면으로 돌아간다", "WXDi-P13-004A", function(t)
  base(t)
  local u = t:put(t:no("WXDi-P13-004A"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, u)))
  t:expect(to_main(t))
  t:expect(t:cid(u) == t:no("WXDi-P13-004B") and t:count(0, "signi_left") + t:count(0, "signi_center") + t:count(0, "signi_right") == 1, "시그니로 장에")
  t:single(u, EFFECT_UPDATE_POWER, -20000, 0)  -- 룰 처리로 바니시
  t:expect(t:answer(t:action(ACT_END)) or true)
  t:step()
  t:expect(t:is_in(u, 0, "exclude") and t:cid(u) == t:no("WXDi-P13-004A"), "제외되고 앞면")
end)

case("白熱する黒白: 라이프 1장 이하면 뒤집어 《REV:アンコーリング》로 장에, 아니면 스펠로 트래시", "PR-Di017A, PR-Di017B", function(t)
  for _, low in ipairs{true, false} do
    base(t)
    local sp = t:put(t:no("PR-Di017A"), 0, "hand")
    for _ = 1, 2 do t:put(OPP, 0, "ena") end
    if low then
      for _, x in ipairs(t:cards(0, "life_cloth")) do t:move(x, 0, "trash") end
      t:put(OPP, 0, "life_cloth")
    end
    main(t)
    t:expect(t:answer(t:action(ACT_USE, sp)))
    t:expect(to_main(t))
    if low then
      t:expect(t:cid(sp) == t:no("PR-Di017B") and not t:is_in(sp, 0, "trash"), "시그니로 장에")
    else
      t:expect(t:is_in(sp, 0, "trash") and t:cid(sp) == t:no("PR-Di017A"), "스펠로 트래시")
    end
  end
end)

case("未知の邂逅: 패·에나를 모두 트래시에 두고 5장 이상이면 뒤집어 《未知の巫女　マユ》로 그로우, 상대 시그니는 능력을 잃는다", "WXDi-P13-003A, WXDi-P13-003B FAQ 2", function(t)
  base(t, TAMA3)  -- マユ는 ＜タマ/イオナ＞
  local m = t:put(t:no("WXDi-P13-003A"), 0, "lrig_deck")
  for _ = 1, 3 do t:put(OPP, 0, "hand") end
  for _ = 1, 2 do t:put(OPP, 0, "ena") end
  local x = t:put(MID, 1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, m)))
  t:expect(to_main(t))
  t:expect(t:count(0, "hand") == 0 and t:count(0, "ena") == 0)
  t:expect(t:is_in(m, 0, "lrig_center") and t:cid(m) == t:no("WXDi-P13-003B") and t:level(m) == 4, "マユ로 그로우")
  t:expect(t:keyword(x, EFFECT_LOSE_ABILITY), "상대 시그니는 능력을 잃는다")
end)

case("夢限　-Q-: 그로우 페이즈마다 리미트 +1, 9 이상이면 다 섞고 제외한 뒤 -A-로 뒤집혀 5장 뽑고 에나 차지 5", "WXDi-P11-010A FAQ 2, WXDi-P11-010B", function(t)
  t:start{db = true, seed = 1}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV3, 3, 8, {"ウムル"}, COLOR_WHITE)
  t:fill(OPP, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(OPP, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV3, 1, "lrig_center")
  local q = t:put(t:no("WXDi-P11-010A"), 0, "lrig_center")
  local ld = t:put(LV3, 0, "lrig_deck")
  local s = t:put(OPP, 0, "signi_left")
  t:put(OPP, 0, "hand")
  t:put(OPP, 0, "trash")
  t:single(q, EFFECT_UPDATE_LIMIT, 3, 0)  -- 5 + 3 = 8. 이번 그로우 페이즈에 9
  t:begin(0, PHASE_GROW)
  t:expect(to_main(t))
  t:expect(t:cid(q) == t:no("WXDi-P11-010B"), "-A-로")
  t:expect(t:is_in(ld, 0, "exclude") and t:is_in(s, 0, "exclude"), "루리그 덱·장의 카드는 제외")
  t:expect(t:count(0, "hand") == 5 and t:count(0, "ena") == 5 and t:count(0, "trash") == 0, "섞고 5장 뽑고 에나 차지 5")
end)
