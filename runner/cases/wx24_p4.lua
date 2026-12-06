-- WX24-P4 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(3자리) → cid
local FILL, RED, GREEN, BLACK, OPP = 100, 101, 102, 103, 104

local function p4(t)
  t:start{db = true, seed = 1}
  for i = 1, 105 do N[("%03d"):format(i)] = t:no(("WX24-P4-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:card{cid = RED, power = 1000, level = 1, color = COLOR_RED}
  t:card{cid = GREEN, power = 1000, level = 1, color = COLOR_GREEN}
  t:card{cid = BLACK, power = 1000, level = 1, color = COLOR_BLACK}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다. attacker 플레이어는 어택 스텝마다 첫 후보로 어택한다
local function drive(t, want, player, attacker)
  for _ = 1, 160 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if (r.hint == HINT_ATTACK_LRIG or r.hint == HINT_ATTACK_SIGNI) and r.player == attacker and #r.options > 0 then t:answer(r.options[1]) goto next end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- ── EFFECT_ADD_NAME 013 リメンバ・ナイト ──

local function named(t)
  -- 장에 《占星術の巫女　リメンバ・ドウン》(WX24-P3-014)라는 이름의 루리그가 있으면 ＋1000
  t:card{cid = 909801, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909801, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(function(x) return x:IsCardName(]] .. t:no("WX24-P3-014") .. [[) end,e:GetHandlerPlayer(),LOCATION_LRIG,0,nil):GetCount()>0 end)
  e1:SetValue(1000)
  c:RegisterEffect(e1)
end]])
  return t:put(909801, 0, "signi_left")
end

case("P4-013: 루리그 트래시의 레벨 3 ＜リメンバ＞와 같은 카드명으로도 취급한다", "WX24-P4-013 FAQ 1", function(t)
  p4(t)
  t:put(N["013"], 0, "lrig_center")
  t:put(t:no("WX24-P3-014"), 0, "lrig_trash")
  local x = named(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(x) == 2000, "リメンバ・ドウン이 있는 것으로 본다: " .. t:power(x))
end)

case("P4-013: 루리그 트래시에 레벨 3 ＜リメンバ＞가 없으면 그 이름이 아니다", "WX24-P4-013 FAQ 1", function(t)
  p4(t)
  t:put(N["013"], 0, "lrig_center")
  local x = named(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(x) == 1000, "이름이 없다: " .. t:power(x))
end)

-- ── EFFECT_CRUSH_SUBSTITUTE 009 落葉帰根 ──

case("P4-009: 상대 시그니에 의해 크러시되는 경우 대신 덱 위 10장을 트래시에", "WX24-P4-009", function(t)
  p4(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  local a = t:put(N["009"], 0, "lrig_deck")
  t:put(GREEN, 0, "ena")
  t:put(BLACK, 0, "ena")
  t:put(OPP, 1, "signi_center")
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  local r = drive(t, HINT_DEFENSE, 0)
  t:expect(r and t:answer(t:action(ACT_USE, a)), "상대 어택 페이즈에 쓴다")
  t:expect(drive(t, HINT_SCRIPT, 0, 1) and t:answer(1), "크러시 때 대신할지 묻는다")
  t:step()
  t:expect(t:count(0, "life_cloth") == 5, "크러시되지 않았다")
  -- 덱 15장 + 코스트로 트래시에 간 에나 2장을 섞은 17장에서 10장
  t:expect(t:count(0, "main_deck") == 7, "덱 위 10장을 트래시에: " .. t:count(0, "main_deck"))
end)

-- ── GUARD_COST_ANY_HAND 026 クロス・ソード ──

case("P4-026: 흰색과 다른 색 시그니를 패에 넣으면 센터 루리그가 「가드 대신 패 1장」을 얻는다", "WX24-P4-026 FAQ 1", function(t)
  p4(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  local a = t:put(N["026"], 0, "lrig_deck")
  local w = t:put(FILL, 0, "main_deck")
  local rd = t:put(RED, 0, "main_deck")
  local plain = t:put(GREEN, 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_USE, a)))
  local r = drive(t, HINT_SELECT, 0)
  t:expect(r and t:answer(w, rd), "흰색·적색 시그니 2장")
  t:expect(drive(t, HINT_MAIN, 0), "처리 끝")
  t:expect(t:answer(t:action(ACT_END)))
  local g = drive(t, HINT_GUARD, 0, 1)
  t:expect(g, "상대 루리그 어택에 가드를 묻는다")
  local found = false
  for _, o in ipairs(g and g.options or {}) do if o == plain then found = true end end
  t:expect(found, "가드 아이콘이 없는 패도 후보")
  t:expect(t:answer(plain))
  t:step()
  t:expect(t:is_in(plain, 0, "trash"), "버렸다")
  t:expect(t:count(0, "life_cloth") == 5, "데미지를 막았다")
end)

-- ── EFFECT_NO_ATTACK_NEGATE 016 ちより　最終章 ──

local function negator(t, guard)
  -- 어택하면 자기 효과로 그 어택을 무효로 하는 시그니. guard면 「あなたの効果によってシグニのアタックは無効にならない」도 건다
  t:card{cid = 909802, power = 5000, level = 1, color = COLOR_RED}
  t:script(909802, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function() Duel.NegateAttack() end)
  c:RegisterEffect(e1)
  ]] .. (guard and [[
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetCode(EFFECT_NO_ATTACK_NEGATE)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(1,0)
  c:RegisterEffect(e2)
  ]] or "") .. [[
end]])
  return t:put(909802, 0, "signi_center")
end

case("P4-016: 「あなたの効果によってシグニのアタックは無効にならない」면 자기 효과의 무효를 무시한다", "WX24-P4-016 FAQ 2", function(t)
  p4(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  negator(t, true)
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_MAIN, 1, 0)
  -- 시그니 1점 + 루리그 1점
  t:expect(t:count(1, "life_cloth") == 3, "어택이 그대로 통했다: " .. t:count(1, "life_cloth"))
end)

case("P4-016: 그 효과가 없으면 자기 효과로 어택이 무효가 된다", "WX24-P4-016 FAQ 2", function(t)
  p4(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  negator(t, false)
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_MAIN, 1, 0)
  -- 루리그 1점만
  t:expect(t:count(1, "life_cloth") == 4, "시그니 어택은 무효: " .. t:count(1, "life_cloth"))
end)

-- ── EFFECT_MOVE_REDIRECT + EFFECT_FLAG_NEXT_USE 050 轟砲　ハウザー ──

case("P4-050: 【起】 뒤 이 시그니의 효과로 바니시되는 상대 시그니는 트래시로", "WX24-P4-050", function(t)
  p4(t)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  local h = t:put(N["050"], 0, "signi_center")
  local a = t:put(OPP, 1, "signi_left")
  local b = t:put(OPP, 1, "signi_right")
  t:fill(FILL, 0, "hand", 2)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)), "【起】《ダウン》")
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_END)))
  -- 어택 페이즈 개시 시: 대상 a, 패 1장 버리고 바니시
  local r = drive(t, HINT_TARGET, 0)
  t:expect(r and t:answer(a))
  drive(t, HINT_PRE_ATTACK, 0)
  t:expect(t:is_in(a, 1, "trash"), "트래시로")
  t:expect(not t:is_in(b, 1, "trash"), "다른 시그니는 그대로")
end)
