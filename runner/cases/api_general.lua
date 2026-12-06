-- 범용으로 합친 효과 API(API 3.12): 놓이는 곳 바꾸기·이동 금지·스킵·어택 횟수·파워 반전·데미지 막기.
-- 근거는 예전 전용 코드를 쓰던 카드의 FAQ·용어집과 같다. 여기서는 새 형태(범위·값)로도 같은 결과가 나오는지 본다

local WS, OPP, LV = 200000, 101000, 300400
local OPP2 = 101002  -- 레벨 2 시그니

local function base(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(OPP2, 3000, COLOR_RED, 2)
  t:lrig(LV, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV, 1, "lrig_center")
  return t:put(LV, 0, "lrig_center")
end

-- 시험용 카드: 【起】(코스트 없음)으로 op를 한다. op는 (e,tp) 함수 본문 문자열
local function tester(t, cid, op, extra)
  t:card{cid = cid, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(cid, ([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) %s end)
  c:RegisterEffect(e1)
  %s
end]]):format(op, extra or ""))
end

local function main(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- wants 중 처음 오는 힌트를 돌려준다. 그 밖의 요청은 끝내기·첫 선택지로
local function first_of(t, wants)
  for _ = 1, 80 do
    t:step()
    local r = t:request()
    if not r then return nil end
    for _, w in ipairs(wants) do
      if r.hint == w then return w end
    end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  return nil
end

case("EFFECT_NO_MOVE(NOMOVE_BOUNCE): 효과로 패에 돌아가지 않지만 바니시는 된다", "WX13-029, 용어집: バニッシュ", function(t)
  base(t)
  tester(t, 909601, [[
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    Duel.SendToHand(g)
    Duel.Banish(g)]])
  local h = t:put(909601, 0, "signi_left")
  local x = t:put(OPP, 1, "signi_left")
  t:single(x, EFFECT_NO_MOVE, NOMOVE_BOUNCE, 1)
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(x, 1, "ena"), "패로는 가지 않고 바니시로 에나에")
end)

case("EFFECT_NO_MOVE(NOMOVE_BANISH): 효과 바니시를 막는다. 트래시에 두는 것은 막지 않는다", "WDK08-L06, 용어집: バニッシュ", function(t)
  base(t)
  tester(t, 909602, [[
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    Duel.Banish(g)]])
  local h = t:put(909602, 0, "signi_left")
  local x = t:put(OPP, 1, "signi_left")
  t:single(x, EFFECT_NO_MOVE, NOMOVE_BANISH, 1)
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(x, 1, "signi_left"), "바니시되지 않는다")
end)

case("EFFECT_MOVE_REDIRECT(FIELD, 대상 필터): 레벨 1인 상대 시그니만 바니시되면 트래시로", "WX21-005, WX09-022", function(t)
  base(t)
  tester(t, 909603, [[
    Duel.Banish(Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil))]], [[
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetCode(EFFECT_MOVE_REDIRECT)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(0,LOCATION_SZONE)
  e2:SetTarget(function(e,x) return x:GetLevel()==1 end)
  e2:SetValue(aux.REDIRECT.BANISH_TO_TRASH)
  c:RegisterEffect(e2)]])
  local h = t:put(909603, 0, "signi_left")
  local a = t:put(OPP, 1, "signi_left")
  local b = t:put(OPP2, 1, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(a, 1, "trash"), "레벨 1은 트래시")
  t:expect(t:is_in(b, 1, "ena"), "레벨 2는 에나")
end)

case("EFFECT_SKIP_PHASE(STEP_SIGNI_ATTACK): 시그니 어택 스텝을 건너뛰고 루리그 어택 스텝으로", "WX13-005, 용어집: スキップ", function(t)
  base(t)
  t:put(WS, 0, "signi_left")
  t:field(EFFECT_SKIP_PHASE, STEP_SIGNI_ATTACK, 0, 1, 0)
  t:begin(0, PHASE_ATTACK)
  t:expect(first_of(t, {HINT_ATTACK_SIGNI, HINT_ATTACK_LRIG}) == HINT_ATTACK_LRIG)
end)

case("EFFECT_ATTACK_COUNT(플레이어에, 1): 시그니 어택 스텝에 시그니로 합계 한 번만", "WX13-005A", function(t)
  base(t)
  local a = t:put(WS, 0, "signi_left")
  t:put(WS, 0, "signi_right")
  t:field(EFFECT_ATTACK_COUNT, 1, 1, 0, 1)
  t:begin(0, PHASE_ATTACK)
  t:expect(first_of(t, {HINT_ATTACK_SIGNI}) == HINT_ATTACK_SIGNI and t:answer(a))
  t:expect(first_of(t, {HINT_ATTACK_SIGNI, HINT_ATTACK_LRIG}) == HINT_ATTACK_LRIG, "두 번째 시그니는 어택할 수 없다")
end)

case("EFFECT_INVERT_POWER(카드에, POWER_INVERT_MINUS): 상대가 건 －만 ＋로, 자기 －는 그대로", "WXDi-P00-039", function(t)
  base(t)
  local x = t:put(WS, 0, "signi_left")
  t:single(x, EFFECT_INVERT_POWER, POWER_INVERT_MINUS, 0)
  main(t)
  t:single(x, EFFECT_UPDATE_POWER, -2000, 1)
  t:single(x, EFFECT_UPDATE_POWER, -1000, 0)
  t:expect(t:power(x) == 2000, "1000 + 2000 - 1000 = " .. t:power(x))
end)

case("EFFECT_NO_DAMAGE(aux.DAMAGE.OPP_LRIG_ATTACK, NEXT_USE): 루리그 어택 데미지만 한 번 막는다", "WXK01-002, WX14-003", function(t)
  base(t)
  t:card{cid = 909604, power = 1000, level = 1, color = COLOR_RED}
  t:script(909604, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_NO_DAMAGE)
  e1:SetProperty(EFFECT_FLAG_NEXT_USE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetValue(aux.DAMAGE.OPP_LRIG_ATTACK)
  c:RegisterEffect(e1)
end]])
  local c = t:center(0)
  local a = t:put(WS, 0, "signi_left")
  t:put(909604, 1, "signi_left")  -- 정면(상대 오른쪽)은 비워 둔다
  t:begin(0, PHASE_ATTACK)
  t:expect(first_of(t, {HINT_ATTACK_SIGNI}) == HINT_ATTACK_SIGNI and t:answer(a))
  t:expect(first_of(t, {HINT_ATTACK_LRIG}) == HINT_ATTACK_LRIG)
  t:expect(t:count(1, "life_cloth") == 4, "시그니 어택은 막지 않는다 " .. t:count(1, "life_cloth"))
  t:expect(t:answer(c))
  t:expect(first_of(t, {HINT_MAIN, HINT_ATTACK_LRIG, HINT_ATTACK_SIGNI}) ~= nil or true)
  t:expect(t:count(1, "life_cloth") == 4, "루리그 어택은 막는다 " .. t:count(1, "life_cloth"))
end)

case("Duel.CanPutAll: 리미트를 넘은 상태여도 0장은 늘 낼 수 있다(「２枚まで」에서 0장)", "WXDi-P13-002, WXDi-P13-029 FAQ 1", function(t)
  local lv = base(t)
  tester(t, 909605, [[
    PUT0=Duel.CanPutAll(Group.CreateGroup(),tp)
    PUT1=Duel.CanPutAll(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),tp)]])
  local h = t:put(909605, 0, "signi_left")
  t:put(WS, 0, "hand")
  t:single(lv, EFFECT_UPDATE_LIMIT, -11, 1)  -- 리미트 0: 장의 시그니(레벨 1)만으로 넘친다
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:global("PUT0") == true, "0장은 된다")
  t:expect(t:global("PUT1") == false, "1장은 리미트를 넘어 안 된다")
end)
