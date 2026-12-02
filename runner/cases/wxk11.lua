-- WXK11 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local WS, OPP, MID, LV4, LV0 = 200000, 101000, 101500, 300100, 300101
local GREEN, BLACK, BLUE = 202000, 202003, 202002

local function base(t, opts)
  opts = opts or {}
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(MID, 9000, COLOR_RED, 3)
  t:signi(GREEN, 1000, COLOR_GREEN, 1)
  t:signi(BLACK, 1000, COLOR_BLACK, 1)
  t:signi(BLUE, 1000, COLOR_BLUE, 1)
  t:lrig(LV4, 4, 11, opts.types or {"タマ"}, opts.color or COLOR_WHITE)
  t:lrig(LV0, 0, 0, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  if opts.setup then opts.setup() end
  t:put(opts.opp or LV4, 1, "lrig_center")
  return t:put(opts.center or LV4, 0, "lrig_center")
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function use(t, c) t:expect(t:answer(t:action(ACT_USE, c))) end

-- 그 힌트가 올 때까지 다른 요청은 첫 선택지로(메인·어택 창은 넘긴다)
local function until_hint(t, ...)
  local want = {...}
  t:step()
  for _ = 1, 80 do
    local r = t:request()
    if not r then return false end
    for _, h in ipairs(want) do if r.hint == h then return true end end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:expect(t:answer(pass)) else t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))) end
    t:step()
  end
  return false
end

-- 다음 메인 창(HINT_MAIN) 또는 어택 쪽 창이 올 때까지. 「〜してもよい」는 한다
local function next_window(t)
  t:step()
  for _ = 1, 40 do
    local r = t:request()
    if not r then return nil end
    if r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then return r.hint end
    if (r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER) and #r.options == 2 and r.options[1] == 0 and r.options[2] == 1 then t:expect(t:answer(1))
    else t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))) end
    t:step()
  end
end

-- 7번 줄 「そのアタックがすべて【ガード】されていた」(Duel.IsAttackGuarded)
local function lrig_attack(t, guard)
  local c = base(t)
  t:put(t:no("WXK11-006"), 0, "key")
  t:card{cid = 909100, power = 1000, level = 1, guard = 1}
  local g = guard and t:put(909100, 1, "hand")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_LRIG) and t:answer(c))
  if g then t:expect(t:wait(HINT_GUARD) and t:answer(g)) end
  return c
end

case("タマＶＳウリス: 루리그 어택을 모두 【ガード】하면 그 어택 종료 시 그 루리그를 업", "WXK11-006 FAQ 3·4", function(t)
  local c = lrig_attack(t, true)
  t:step()
  t:expect(t:flags(c) & CF_DOWN == 0, "업")
  t:expect(t:count(1, "life_cloth") == 5)
end)

case("タマＶＳウリス: 가드하지 않으면 업하지 않는다", "WXK11-006", function(t)
  local c = lrig_attack(t, false)
  t:step()
  t:expect(t:flags(c) & CF_DOWN ~= 0, "다운 그대로")
  t:expect(t:count(1, "life_cloth") == 4)
end)

case("ピルルクＶＳリメンバ: 어택으로 다운한 시그니도 동결(어느 쪽 시그니든)", "WXK11-015 FAQ 2", function(t)
  base(t)
  t:put(t:no("WXK11-015"), 0, "key")
  local a = t:put(WS, 0, "signi_center")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:step()
  t:expect(t:flags(a) & CF_FROZEN ~= 0, "동결")
end)

case("アルフォウＶＳハイティ: 상대 루리그 트래시의 아츠를 색을 무시하고 쓰고, 그 뒤 제외", "WXK11-016", function(t)
  base(t)
  local k = t:put(t:no("WXK11-016"), 0, "key")
  local a = t:put(t:no("WXK11-010"), 1, "lrig_trash")  -- 水天二碧《緑》《青》
  t:put(WS, 0, "ena")
  t:put(WS, 0, "ena")
  main(t)
  local hand = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_ABILITY, k, 0)))
  t:expect(t:wait(HINT_TARGET) and t:answer(a))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1), "쓸까")
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:count(0, "hand") == hand + 3 and t:count(0, "ena") == 0, "백 에나 2장으로 내고 3장 뽑는다")
  t:expect(t:is_in(a, 1, "exclude") and t:is_in(k, 0, "lrig_trash"), "체크 존에서 제외로")
end)

case("コードラビラント クイン: 「バトルしたとき」는 배틀 전에 처리한다. 상대 시그니를 덱 맨 아래로, 퀸은 남는다", "WXK11-022 FAQ 3·4", function(t)
  base(t)
  t:signi(909110, 13000, COLOR_RED, 1)
  local q = t:put(t:no("WXK11-022"), 1, "signi_center")
  local a = t:put(909110, 0, "signi_center")
  local hand = t:count(1, "hand")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:expect(until_hint(t, HINT_ATTACK_LRIG), "배치 바꾸기(첫 【自】)는 넘긴다")
  t:expect(t:is_in(a, 0, "main_deck") and t:is_in(q, 1, "signi_center"), "어택한 시그니가 덱으로, 퀸은 장에")
  t:expect(t:count(1, "hand") == hand + 1, "퀸 쪽이 1장 뽑는다")
  t:expect(t:count(1, "life_cloth") == 5, "배틀도 대미지도 없다")
end)

case("コードアンチ ヘルボロス: 바니시된 시그니의 떠나기 직전 파워보다 낮은 상대 시그니를 바니시", "WXK11-020", function(t)
  base(t)
  t:put(t:no("WXK11-020"), 0, "signi_left")
  t:signi(909111, 5000, COLOR_RED, 1)
  t:signi(909112, 4000, COLOR_RED, 1)
  local big = t:put(909111, 1, "signi_center")
  local low = t:put(909112, 1, "signi_left")
  t:single(big, EFFECT_UPDATE_POWER, -1000, 1)  -- 4000: 직전 파워 4000보다 낮지 않다
  t:card{cid = 909113, power = 1000, level = 1, color = COLOR_RED}
  t:script(909113, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) for x in Duel.GetMatchingGroup(function(y) return y:GetPower()==4000 and y:GetLevel()==1 end,tp,0,LOCATION_SZONE,nil):Iter() do if x:IsInZone("signi_center") then Duel.Banish(x) end end end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(909113, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(big, 1, "ena") and t:is_in(low, 1, "signi_left"), "같은 4000은 바니시하지 않는다")
end)

case("コードＶＬ 健屋花那: 그 어택으로 대미지를 주지 않았으면 레벨이 낮은 시그니를 업", "WXK11-018", function(t)
  base(t)
  local h = t:put(t:no("WXK11-018"), 0, "signi_center")
  local w = t:put(WS, 0, "signi_left")
  t:put(MID, 1, "signi_center")  -- 정면 시그니: 배틀만, 대미지 없음
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(w))
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(h))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(w), "업할 대상")
  t:step()
  t:expect(t:flags(w) & CF_DOWN == 0, "대미지가 없어 업")
end)

-- 라이프 버스트를 낼 때까지 상대(1)가 루리그로 어택
local function opp_lrig_attack_to_burst(t)
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_ATTACK_LRIG) and t:answer(t:center(1)))  -- 상대 시그니가 없어 시그니 어택은 묻지 않는다
  t:expect(until_hint(t, HINT_LIFEBURST) and t:answer(1))
  t:step()
end

case("聖墓の蒼天 ムンカルン: 같은 레벨 짝이 없으면 대상을 고르지 않고 아무것도 넣지 않는다", "WXK11-023 FAQ 4, AI 대전 seed 5889", function(t)
  base(t)
  local a = t:put(WS, 0, "trash")
  local b = t:put(MID, 0, "trash")
  t:put(t:no("WXK11-023"), 0, "life_cloth")
  opp_lrig_attack_to_burst(t)
  local r = t:request()
  t:expect(not r or r.hint ~= HINT_TARGET, "고를 수 없는 대상 요청이 오지 않는다")
  t:expect(t:is_in(a, 0, "trash") and t:is_in(b, 0, "trash"), "트래시에 그대로")
end)

case("聖墓の蒼天 ムンカルン: 짝이 있는 시그니만 후보", "WXK11-023 FAQ 4", function(t)
  base(t)
  local a = t:put(WS, 0, "trash")
  local b = t:put(GREEN, 0, "trash")
  t:put(MID, 0, "trash")
  t:put(t:no("WXK11-023"), 0, "life_cloth")
  opp_lrig_attack_to_burst(t)
  local r = t:request()
  t:expect(r and r.hint == HINT_TARGET and #r.options == 2, "레벨 1 두 장만")
  t:expect(t:answer(a, b))
  t:step()
  t:expect(t:is_in(a, 0, "hand") and t:is_in(b, 0, "hand"), "둘 다 패로")
end)
