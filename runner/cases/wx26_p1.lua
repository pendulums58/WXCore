-- WX26-P1(RECOLLECT SELECTOR) 부스터 카드 스크립트 + API 3.28 케이스.
-- 근거: 카드별 FAQ(cards.json), 카드 텍스트, 용어집·룰 가이드

local N = {}
local FILL, OPP5, OPP8, OPP12 = 100, 101, 102, 103

local function p1(t, opp_hand)
  t:start{db = true, seed = 1}
  for i = 1, 117 do
    local ok, cid = pcall(function() return t:no(("WX26-P1-%03d"):format(i)) end)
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

-- ── 1. GUARD_COST_LOSE_ABILITY (WX26-P1-002 スカル・エンペラー) ──

case("P1-002: スカル・エンペラー 리콜렉트4 → 가드 아이콘 없이 능력 상실로 가드", "WX26-P1-002", function(t)
  p1(t)
  -- P0 루리그 트래시에 아츠 4장 (리콜렉트 4 충족)
  for _ = 1, 4 do t:put(N["001"], 0, "lrig_trash") end
  local skull = t:put(N["002"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 4) -- 백 코스트 지불용
  -- P0 패는 비움 (가드 아이콘 없음)
  t:begin(1, PHASE_ATTACK)
  -- P1 어택 페이즈, P0 어택 타이밍(HINT_DEFENSE)에 スカル・エンペラー 사용
  local r = drive(t, HINT_DEFENSE, 0)
  t:expect(r, "P0 방어 타이밍 도달")
  local act = t:action(ACT_USE, skull)
  t:expect(act, "スカル・エンペラー 사용 가능")
  t:answer(act)
  -- 에나 코스트 지불 후 모드 선택(HINT_MODE) 도달 → ② 선택 (옵션 인덱스 2)
  local rm = drive(t, HINT_MODE, 0)
  t:expect(rm, "모드 선택 도달")
  t:answer(rm.options[2])
  -- 방어 스텝 종료 → P1 루리그 어택 → P0 능력 상실 가드(HINT_SCRIPT YesNo) 도달
  local rg = drive(t, HINT_SCRIPT, 0, 1)
  t:expect(rg, "P0 능력 상실 가드 YesNo 도달")
  t:answer(1)
  drive(t, HINT_MAIN, 0)
  t:expect(t:count(0, "life_cloth") == 5, "능력 상실 가드로 루리그 데미지 방어: life=" .. t:count(0, "life_cloth"))
end)

-- ── 2. GUARD_COST_SIGNI_ALT (WX26-P1-073 幻怪 ヤタガラス) ──

case("P1-073: 幻怪 ヤタガラス → 시그니를 장에서 트래시에 두고 가드", "WX26-P1-073", function(t)
  p1(t)
  t:put(N["073"], 0, "signi_left")
  t:begin(1, PHASE_ATTACK)
  local rg = drive(t, HINT_GUARD, 0, 1)
  t:expect(rg, "P0 가드 요청 도달 (시그니 대체 가드)")
  t:expect(#rg.options >= 1, "시그니 트래시 가드 옵션 존재")
  t:answer(rg.options[1])
  drive(t, HINT_MAIN, 0)
  t:expect(t:count(0, "life_cloth") == 5, "시그니 대체 가드로 데미지 방어")
  t:expect(t:count(0, "trash") >= 1, "대체 가드한 시그니가 트래시로 이동")
end)

-- ── 3. EFFECT_DAMAGE_SUBSTITUTE + EFFECT_FLAG_REPLACE_FORCED (WX26-P1-006 スイート・テリトリー ②) ──

case("P1-006: スイート・テリトリー ② → 강제 패 1장 버리기로 데미지 치환 (최대 2회)", "WX26-P1-006", function(t)
  p1(t)
  local sweet = t:put(N["006"], 0, "lrig_deck")
  t:card{cid = 200, power = 1000, level = 1, color = COLOR_BLUE}
  t:fill(200, 0, "ena", 4)
  t:put(FILL, 0, "hand") -- 패 1장만 보유 (1회만 치환 가능)
  t:put(OPP5, 1, "signi_left")
  t:begin(1, PHASE_ATTACK)
  local r = drive(t, HINT_DEFENSE, 0)
  t:expect(r, "P0 방어 타이밍")
  local act = t:action(ACT_USE, sweet)
  t:expect(act, "スイート・テリトリー 사용 가능")
  t:answer(act)
  local rm = drive(t, HINT_MODE, 0)
  t:expect(rm, "모드 선택 도달")
  t:answer(rm.options[2])
  drive(t, HINT_MAIN, 0, 1)
  t:expect(t:count(0, "trash") >= 1, "첫 데미지로 패 1장 강제 버림: trash=" .. t:count(0, "trash"))
  t:expect(t:count(0, "life_cloth") == 4, "두 번째 데미지는 패 없어 치환 불가 → life=4, got=" .. t:count(0, "life_cloth"))
end)

-- ── 4. Duel.GrowAssistToMain + EFFECT_NO_SELF_DOWN_COST (WX26-P1-049 アンリミテッドグロウ！) ──

case("P1-049: アンリミテッドグロウ！ → Lv2 어시스트가 Lv3 메인 루리그로 그로우 + 리미트 +1", "WX26-P1-049", function(t)
  p1(t)
  local center = t:cards(0, "lrig_center")[1]
  t:put(t:no("WXDi-D01-010"), 0, "lrig_assist_left")  -- Lv2 ウムル 어시스트
  t:put(t:no("WXDi-D01-009"), 0, "lrig_assist_right") -- 어시스트 2체 배치(피스 조건)
  t:put(971, 0, "lrig_deck") -- Lv3 ウムル 메인 루리그
  local ug = t:put(N["049"], 0, "lrig_deck")
  t:card{cid = 202, color = COLOR_BLACK}
  t:fill(202, 0, "ena", 6)
  local lim_before = t:limit(center)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local act = t:action(ACT_USE, ug)
  t:expect(act, "アンリミテッドグロウ！ 사용 가능")
  t:answer(act)
  drive(t, HINT_MAIN, 0)
  t:expect(t:limit(center) == lim_before + 1, "센터 리미트 +1: before=" .. lim_before .. " after=" .. t:limit(center))
end)

-- ── 5. EFFECT_NO_BURST + EFFECT_FLAG_NEXT_USE (WX26-P1-083 コードライド トロッコ) ──

case("P1-083: コードライド トロッコ → 센터 루리그 다운으로 다음 어택 크래시 LB 미발동", "WX26-P1-083", function(t)
  p1(t)
  t:put(N["083"], 0, "signi_left")
  t:put(N["076"], 1, "life_cloth") -- LB 있는 카드(패1버리고 3드로우)
  t:begin(0, PHASE_ATTACK)
  -- P0 시그니 어택 → トロッコ 자동능력 발동(YesNo=1) → 센터 루리그 다운 → 크래시 시 LB 미발동
  -- P1 턴 시작 드로우 2장 - 에나 차지 1장 = 1장 (LB 발동 시 4장)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:count(1, "hand") == 1, "LB 미발동 (턴 드로우2 - 에나차지1 = 1): got=" .. t:count(1, "hand"))
  t:expect(t:count(1, "life_cloth") == 5, "라이프 1장 크래시됨 (6→5)")
end)

-- ── 6. WX26-P1-102 コードイート モンブラン (상대 턴 아래 카드 전부 트래시로 장 이탈 회피) ──

case("P1-102: コードイート モンブラン → 상대 턴 아래 카드 있을 때 배니시 회피", "WX26-P1-102", function(t)
  p1(t)
  local tacos = t:put(N["099"], 0, "ena") -- コードイート タコス (<調理>)
  local hand_mont = t:put(N["102"], 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:answer(t:action(ACT_PLAY, hand_mont, "signi_left"))
  -- 【出】 트리거에서 에나의 タコス를 대상으로 선택해 아래에 배치
  local req = t:wait(HINT_TARGET)
  t:expect(req, "モンブラン 【出】 대상 선택 요청")
  t:answer(tacos)
  local r1 = drive(t, HINT_MAIN, 0)
  t:expect(r1, "モンブラン 출현 + 아래에 카드 배치 완료")
  t:expect(t:count(0, "ena") == 0, "タコス가 에나에서 아래로 이동: ena=" .. t:count(0, "ena"))
  t:put(OPP12, 1, "signi_right") -- P0 signi_left의 정면은 P1 signi_right
  t:answer(t:action(ACT_END))
  drive(t, HINT_MAIN, 1)
  t:answer(t:action(ACT_END))
  drive(t, HINT_MAIN, 0, 1)
  t:expect(t:is_in(hand_mont, 0, "signi_left"), "モンブラン이 아래 카드를 트래시에 두고 장에 생존: trash=" .. t:count(0, "trash"))
  t:expect(t:count(0, "trash") >= 1, "아래에 있던 タコス가 트래시로 이동")
end)

-- ── 7. WX26-P1-066 ドライ＝セルケト (상대 시그니 파워 0 이하 → 어택 시 상대 패 1장 버리기 부여) ──

case("P1-066: ドライ＝セルケト → 상대 시그니 파워 0 이하 시 어택 트리거 획득", "WX26-P1-066", function(t)
  p1(t, 2) -- P1 패 2장
  t:put(N["066"], 0, "signi_left")
  t:card{cid = 201, power = 2000, level = 1, color = COLOR_BLACK}
  t:put(201, 1, "signi_center")
  local welsh = t:put(N["108"], 0, "hand")
  t:put(N["107"], 0, "hand") -- 버릴 <微菌> 시그니
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:answer(t:action(ACT_PLAY, welsh, "signi_center"))
  drive(t, HINT_MAIN, 0)
  t:expect(t:count(1, "signi_center") == 0, "상대 시그니 파워 0 이하로 배니시됨")
  t:answer(t:action(ACT_END))
  -- 어택 페이즈 진행 → セルケト 어택 시 상대 패 1장 버림 (2→1), 다음 P1 턴 드로우2 - 에나차지1 = +1 → 2장 (미발동 시 3장)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:count(1, "hand") == 2, "セルケト 부여 능력으로 상대 패 1장 버림 (2-1+2-1=2): hand=" .. t:count(1, "hand"))
end)
