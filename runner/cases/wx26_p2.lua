-- WX26-P2(COLLECTOR'S SELECTION / DIVA) 부스터 카드 스크립트 + API 3.29 케이스.
-- 근거: 카드별 FAQ(cards.json), 카드 텍스트, 용어집·룰 가이드

local N = {}
local FILL, OPP5, OPP8, OPP12 = 100, 101, 102, 103

local function p2(t, opp_hand)
  t:start{db = true, seed = 1}
  for i = 1, 117 do
    local ok, cid = pcall(function() return t:no(("WX26-P2-%03d"):format(i)) end)
    if ok and cid and cid > 0 then N[("%03d"):format(i)] = cid end
  end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP5, 5000, COLOR_RED, 1)
  t:signi(OPP8, 8000, COLOR_RED, 2)
  t:signi(OPP12, 12000, COLOR_RED, 3)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 15)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  if opp_hand then t:fill(FILL, 1, "hand", opp_hand) end
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
end

local function drive(t, want, player, attacker)
  for _ = 1, 200 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if (r.hint == HINT_ATTACK_LRIG or r.hint == HINT_ATTACK_SIGNI) and r.player == attacker and #r.options > 0 then
      t:answer(r.options[1])
      goto next
    end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- ── 1. API 3.29: EFFECT_LOSE_ABILITY SetValue(1) 자기 자신 유지 (WX26-P2-001 ブレード・ワールド) ──

case("P2-001: ブレード・ワールド 익시드2 → 이 아츠로 얻은 능력만 남기고 나머지 상실 + 어택 후 업", "WX26-P2-001 FAQ 3", function(t)
  p2(t)
  for _ = 1, 4 do t:put(N["002"], 0, "lrig_trash") end
  local center = t:cards(0, "lrig_center")[1]
  t:put_under(t:put(t:no("WXDi-D01-001"), 0, "lrig_deck"), center)
  t:put_under(t:put(t:no("WXDi-D01-002"), 0, "lrig_deck"), center)
  t:put_under(t:put(t:no("WXDi-D01-003"), 0, "lrig_deck"), center)
  local bw = t:put(N["001"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 4)
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  t:expect(r, "P0 메인 도달")
  local act = t:action(ACT_USE, bw)
  t:expect(act, "ブレード・ワールド 사용 가능")
  t:answer(act)
  local r2 = drive(t, HINT_MAIN, 0)
  t:expect(r2, "부여 완료 후 메인 복귀")
  t:expect(t:is_in(bw, 0, "lrig_trash"), "bw 사용됨: ltrash=" .. t:count(0, "lrig_trash"))
  -- 3번째 부여 기동 능력(익시드2)은 ACT_END 바로 앞 옵션
  local end_opt = t:action(ACT_END)
  local act_ex = nil
  for _, o in ipairs(r2.options) do
    if o ~= end_opt then act_ex = o end
  end
  t:expect(act_ex, "ブレード・ワールド로 부여된 익시드2 기동 능력 존재 (opts=" .. #r2.options .. ")")
  t:answer(act_ex)
  -- 익시드 2 지불 후에도 부여된 능력(《ターン２回》 어택 후 업)이 살아있어 총 3회 어택
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:count(1, "life_cloth") == 2, "루리그 3회 어택으로 상대 라이프 5→2: got=" .. t:count(1, "life_cloth"))
end)

-- ── 2. API 3.29: EFFECT_NO_DAMAGE_REPLACE (WX26-P2-058 コードアクセル ブルドーザー) ──

case("P2-058: コードアクセル ブルドーザー → 상대 라이프 0일 때 시그니 배리어 무시하고 승리", "WX26-P2-058", function(t)
  p2(t)
  while t:count(1, "life_cloth") > 0 do
    local lc = t:cards(1, "life_cloth")[1]
    t:move(lc, 1, "trash")
  end
  t:put(N["058"], 0, "signi_left")
  t:card{cid = 250, type = TYPE_SPELL, color = COLOR_WHITE, cost = ""}
  t:script(250, [[
    local s,id=GetID()
    function s.initial_effect(c)
      local e=Effect.CreateEffect(c)
      e:SetType(EFFECT_TYPE_ACTIVATE)
      e:SetOperation(function(e,tp) Duel.GainBarrier(1-tp, 0, 1) end)
      c:RegisterEffect(e)
    end
  ]])
  local sp = t:put(250, 0, "hand")
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  local act = t:action(ACT_USE, sp)
  t:expect(act, "배리어 부여 스펠 사용 가능")
  t:answer(act)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:winner() == 0, "배리어 무시 데미지로 P0 승리: winner=" .. tostring(t:winner()))
end)

-- ── 3. API 3.29: EFFECT_ASSIST_GROW_UNDER (WX26-P2-049 アシスト・ストリーム) ──

case("P2-049: アシスト・ストリーム → 어시스트 그로우 시 {C} 코스트를 루리그 밑 카드로 지불", "WX26-P2-049", function(t)
  p2(t)
  -- 센터: 백(WXDi-D01-004), 어시스트 좌: 흑(WXDi-D01-009), 어시스트 우: 청(WXDi-D01-006) → 드림팀 3색 충족
  local assist1 = t:put(t:no("WXDi-D01-009"), 0, "lrig_assist_left")
  t:put(t:no("WXDi-D01-006"), 0, "lrig_assist_right")
  t:put_under(t:put(FILL, 0, "trash"), assist1)
  t:put_under(t:put(FILL, 0, "trash"), assist1)
  -- Lv2 어시스트(그로우 코스트 {C} 등) 루리그 덱에 배치
  local assist2 = t:put(t:no("WXDi-D01-010"), 0, "lrig_deck")
  local st = t:put(N["049"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  local act = t:action(ACT_USE, st)
  t:expect(act, "アシスト・ストリーム 사용 가능")
  t:answer(act)
  local r2 = drive(t, HINT_MAIN, 0)
  t:expect(r2, "메인 복귀")
  -- 에나 비우고 어시스트 그로우 시도
  while t:count(0, "ena") > 0 do t:move(t:cards(0, "ena")[1], 0, "trash") end
  local grow_act = t:action(ACT_GROW, assist2)
  t:expect(grow_act, "에나 0이어도 루리그 밑 카드로 어시스트 그로우 가능")
end)

-- ── 4. API 3.29: EFFECT_TREAT_SIGNI (WX26-P2-084 暗躍の喫茶) ──

case("P2-084: 暗躍の喫茶 → 트래시에서 자신 효과로 레벨 1 시그니로 취급되어 회수 가능", "WX26-P2-084", function(t)
  p2(t)
  local cafe = t:put(N["084"], 0, "trash")
  -- ラ星 ガリレオ(cid=4475): 【出】에나 존 우주 시그니 1장 트래시 → 트래시에서 가드 아이콘 없는 Lv1 시그니 1장 회수
  t:put(4445, 0, "ena") -- 羅星 ケプラー (<우주> 시그니)
  local galileo = t:put(4475, 0, "hand")
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  t:answer(t:action(ACT_PLAY, galileo, "signi_left"))
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(cafe, 0, "hand"), "暗躍の喫茶가 Lv1 시그니로 취급되어 패로 회수됨")
end)

-- ── 5. WX26-P2-004 闇夜宴灯 (크래시 제한 2장) ──

case("P2-004: 闇夜宴灯 → 이번 턴 자신 라이프 크로스는 최대 2장까지만 크래시", "WX26-P2-004", function(t)
  p2(t)
  local yami = t:put(N["004"], 0, "lrig_deck")
  t:card{cid = 251, power = 1000, level = 1, color = COLOR_RED}
  t:fill(251, 0, "ena", 4)
  -- 상대 시그니 3장 배치 (3 + 루리그 1 = 총 4회 어택)
  t:put(OPP5, 1, "signi_left")
  t:put(OPP5, 1, "signi_center")
  t:put(OPP5, 1, "signi_right")
  t:begin(1, PHASE_ATTACK)
  local r = drive(t, HINT_DEFENSE, 0)
  t:expect(r, "P0 방어 타이밍")
  local act = t:action(ACT_USE, yami)
  t:expect(act, "闇夜宴灯 사용 가능")
  t:answer(act)
  local ro = drive(t, HINT_MODE, 0)
  t:expect(ro, "모드 선택 도달")
  t:answer(ro.options[2]) -- ② 크래시 상한 2장 선택
  drive(t, HINT_MAIN, 0, 1)
  t:expect(t:count(0, "life_cloth") == 3, "4회 어택에도 크래시 상한 2장 → life=3, got=" .. t:count(0, "life_cloth"))
end)

-- ── 6. WX26-P2-011 ファイブ・グラン・クロス (5개 중 최대 2개 선택) ──

case("P2-011: ファイブ・グラン・クロス → 5개 모드 중 2개 선택 실행", "WX26-P2-011", function(t)
  p2(t)
  local fgc = t:put(N["011"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 4)
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  local act = t:action(ACT_USE, fgc)
  t:expect(act, "ファイブ・グラン・クロス 사용 가능")
  t:answer(act)
  local rm = drive(t, HINT_MODE, 0)
  t:expect(rm, "모드 선택 도달")
  t:expect(rm.max == 2, "5개 중 최대 2개 선택: min=" .. tostring(rm.min) .. " max=" .. tostring(rm.max))
  t:answer(rm.options[1], rm.options[2])
  drive(t, HINT_MAIN, 0)
  t:expect(t:is_in(fgc, 0, "lrig_trash"), "아츠 사용 후 루리그 트래시로 이동")
end)

-- ── 7. WX26-P2-057 紅将姫 アーサー (상대 턴 이탈 대체) ──

case("P2-057: 紅将姫 アーサー → 상대 턴 시그니 배니시 시 밑 카드 트래시로 대체 생존", "WX26-P2-057", function(t)
  p2(t)
  local base = t:put(FILL, 0, "trash")
  local arthur = t:put(N["057"], 0, "signi_left")
  t:put_under(base, arthur)
  t:signi(252, 15000, COLOR_RED, 3)
  t:put(252, 1, "signi_right") -- P0 left의 정면은 P1 right
  t:begin(1, PHASE_ATTACK)
  drive(t, HINT_MAIN, 0, 1)
  t:expect(t:is_in(arthur, 0, "signi_left"), "밑 카드 트래시 대체로 アーサー 생존")
  t:expect(t:is_in(base, 0, "trash"), "밑 카드가 트래시로 이동")
end)

-- ── 8. WX26-P2-066 羅菌姫 エボラス (정면 시그니 배니시 → 에나 대신 트래시) ──

case("P2-066: 羅菌姫 エボラス → 어택 페이즈 중 정면 시그니 배니시 시 에나 대신 트래시", "WX26-P2-066", function(t)
  p2(t)
  t:put(N["066"], 0, "signi_left") -- 파워 12000
  local opp = t:put(OPP5, 1, "signi_right") -- 정면 시그니 (파워 5000)
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:is_in(opp, 1, "trash"), "정면 시그니가 에나 대신 트래시로 이동")
end)

-- ── 9. WX26-P2-082 紅英 ジェームズ (같은 파워 상대 어쌔신) ──

case("P2-082: 紅英 ジェームズ → 기동 능력으로 같은 파워 시그니 상대 어쌔신 부여", "WX26-P2-082", function(t)
  p2(t)
  -- 제임스 파워 8000, 정면에 파워 8000 시그니 배치
  local james = t:put(N["082"], 0, "signi_left")
  t:put(4463, 0, "ena") -- <영지> 시그니 2장
  t:put(4464, 0, "ena")
  local opp = t:put(OPP8, 1, "signi_right")
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  local act = t:action(ACT_ABILITY, james)
  t:expect(act, "ジェームズ 기동 능력 사용 가능")
  t:answer(act)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:is_in(opp, 1, "signi_right"), "어쌔신으로 전투 회피 → 상대 시그니 생존")
  t:expect(t:count(1, "life_cloth") == 3, "어쌔신 데미지 + 루리그 어택으로 라이프 5→3: got=" .. t:count(1, "life_cloth"))
end)

-- ── 10. WX26-P2-095 翠英 バベッジ (0~5 선언으로 파워 +N*1000) ──

case("P2-095: 翠英 バベッジ → 코인 기동으로 숫자 선언 파워 업", "WX26-P2-095", function(t)
  p2(t)
  t:add_coin(0, 2)
  local bab = t:put(N["095"], 0, "signi_left")
  local base_p = t:power(bab)
  t:begin(0, PHASE_MAIN)
  local r = drive(t, HINT_MAIN, 0)
  local act = t:action(ACT_ABILITY, bab)
  t:expect(act, "バベッジ 코인 기동 사용 가능")
  t:answer(act)
  local ro = drive(t, HINT_DECLARE, 0)
  t:expect(ro, "0~5 숫자 선언 도달")
  t:answer(3) -- 숫자 3 (+3000)
  drive(t, HINT_MAIN, 0)
  t:expect(t:power(bab) == base_p + 3000, "파워 +3000 적용: got=" .. tostring(t:power(bab)))
end)

-- ── 스크립트 오류 제보·전수 검사(effect_smoke_cases.cpp)로 고친 것 ──

case("P2-007: 巨砲連撃 2번째 능력, 상대 시그니 존 하나를 정하면 다음 상대 턴에 그 존에서 어택할 수 없다", "WX26-P2-007, 사용자 제보(SelectZone 오류)", function(t)
  p2(t)
  local arts = t:put(N["007"], 0, "lrig_deck")
  t:card{cid = 110, type = TYPE_ARTS, color = COLOR_GREEN}
  t:fill(110, 0, "lrig_trash", 4)
  local center = t:center(0)
  for _ = 1, 2 do t:put_under(t:put(t:no("WXDi-D01-004"), 0, "lrig_deck"), center) end
  t:card{cid = 111, power = 1000, level = 1, color = 31}
  t:fill(111, 0, "ena", 8)
  local a, b = t:put(OPP5, 1, "signi_left"), t:put(OPP5, 1, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(drive(t, HINT_MAIN, 0))
  local act = t:action(ACT_USE, arts, 0)
  if not act then
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(drive(t, HINT_PRE_ATTACK, 0))
    act = t:action(ACT_USE, arts, 0)
  end
  t:expect(act, "아츠를 쓸 수 있다")
  t:answer(act)
  local r
  for _ = 1, 20 do
    t:step()
    r = t:request()
    if r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK then break end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
  end
  local second = t:action(ACT_ABILITY, center, 1)
  t:expect(second, "얻은 능력")
  t:answer(second)
  r = drive(t, HINT_ZONE, 0)
  t:expect(r and #r.options == 3, "상대 시그니 존 셋")
  t:answer(r.options[1])
  for _ = 1, 60 do
    t:step()
    r = t:request()
    if r.player == 1 and r.hint == HINT_ATTACK_SIGNI then break end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, r.min)) end
  end
  t:expect(r.hint == HINT_ATTACK_SIGNI and #r.options == 1, "한 존의 시그니는 어택할 수 없다: " .. #r.options)
end)

case("P2-075: 羅星 ケプラー 버린 장수만큼 뽑는다", "WX26-P2-075", function(t)
  p2(t)
  t:add_coin(0, 1)
  local k = t:put(N["075"], 0, "signi_left")
  t:fill(FILL, 0, "hand", 3)
  t:begin(0, PHASE_MAIN)
  t:expect(drive(t, HINT_MAIN, 0))
  t:answer(t:action(ACT_ABILITY, k))
  t:step()
  local r = t:request()
  local old = {table.unpack(r.options, 1, 3)}
  t:expect(r.max == 3 and t:answer(table.unpack(old)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:count(0, "hand") == 3 and t:is_in(old[1], 0, "trash"), "3장 버리고 3장: " .. t:count(0, "hand"))
end)

-- ── 「ターン終了時」(EVENT_TURN_END) 097 パワーズ · 085 アオムシ ──

case("P2-097: 턴 종료 시의 ＋2000은 다음 상대의 턴 종료 시까지", "WX26-P2-097 카드 텍스트", function(t)
  p2(t)
  local s = t:put(N["097"], 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  local base = t:power(s)
  t:expect(drive(t, HINT_MAIN, 1), "상대 턴")
  t:expect(t:power(s) == base + 2000, "상대 턴 동안: " .. t:power(s))
  t:expect(drive(t, HINT_MAIN, 0), "다음 내 턴")
  t:expect(t:power(s) == base, "끝났다: " .. t:power(s))
end)

case("P2-085: 이 턴에 패를 버리지 않았으면 턴 종료 시 능력은 발동하지 않는다", "WX26-P2-085 카드 텍스트", function(t)
  p2(t)
  t:fill(N["085"], 0, "main_deck", 1)  -- 덱 맨 위: ＜凶蟲＞
  t:put(N["085"], 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  local hand = t:count(0, "hand")
  t:expect(drive(t, HINT_MAIN, 1), "상대 턴")
  t:expect(t:count(0, "hand") == hand, "드로하지 않는다")
end)

case("P2-035: 夢見る獅子 リワト＝トレ 【起】 → 덱 위 5장을 보고 시그니 2장까지 한 번에 장에, 나머지는 덱 아래", "WX26-P2-035 카드 텍스트", function(t)
  t:start{db = true, seed = 1}
  local FILLS = 100
  t:card{cid = FILLS, power = 1000, level = 1, color = COLOR_WHITE}
  t:fill(FILLS, 0, "main_deck", 10)
  t:fill(FILLS, 1, "main_deck", 10)
  t:fill(FILLS, 0, "life_cloth", 5)
  t:fill(FILLS, 1, "life_cloth", 5)
  local h = t:put(t:no("WX26-P2-035"), 0, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  t:begin(0, PHASE_MAIN)
  drive(t, HINT_MAIN, 0)
  local act = t:action(ACT_ABILITY, h, 1) or t:action(ACT_ABILITY, h, 0)
  t:expect(act and t:answer(act), "아티팩트 사용")
  local r
  for _ = 1, 20 do
    t:step(); r = t:request()
    if not r or r.hint ~= HINT_SCRIPT then break end
    t:answer(1)
  end
  t:expect(r and r.max == 2 and #r.options == 5, "5장 중 2장까지 한 번에: max=" .. tostring(r and r.max) .. " n=" .. tostring(r and #r.options))
  t:expect(t:answer(r.options[1], r.options[2]))
  drive(t, HINT_MAIN, 0)
  local n = 0
  for _, z in ipairs{"signi_left", "signi_center", "signi_right"} do n = n + t:count(0, z) end
  t:expect(n == 2, "시그니 2체가 장에: " .. n)
  t:expect(t:count(0, "main_deck") == 8, "나머지 3장은 덱에: " .. t:count(0, "main_deck"))
  t:expect(t:logs() == 0, "스크립트 오류 없음")
end)
