-- WXDi-P01 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- 대상을 하나 고르고 트래시에 두는 【出】 시그니(레벨은 opts)
local ON_PLAY = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.SendToTrash(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e1)
end
]]

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 Lv3 アト＝トレ
local function p01(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 98 do N[("%03d"):format(i)] = t:no(("WXDi-P01-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏羅：宇宙"}}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs or {"WXDi-D01-004"}) do
    if no ~= "" then out[i] = t:put(t:no(no), 0, zones[i]) end
  end
  return table.unpack(out)
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function pick(t, hint, ...)
  t:expect(t:wait(hint), "힌트 " .. hint)
  t:expect(t:answer(...))
end

-- ── 035 コードハート Ｐロマピ ──

case("P01-035: ＜Card Jockey＞면 상대는 《無》《無》를 더 내야 가드할 수 있다", "WXDi-P01-035 FAQ 1", function(t)
  for _, ena in ipairs{2, 1} do
    p01(t, {"", "SPDi01-11", "SPDi01-12"})
    -- 레벨 3 LION(Pロマピ가 룰로 트래시되지 않게)
    t:card{cid = 120, type = TYPE_LRIG, level = 3, limit = 9, color = COLOR_WHITE, lrig_types = {"LION"}, teams = {"Card Jockey"}}
    local center = t:put(120, 0, "lrig_center")
    t:put(N["035"], 0, "signi_center")
    local g = t:put(t:no("WXDi-D01-020"), 1, "hand")  -- サーバント ＃ (【ガード】)
    t:fill(FILL, 1, "ena", ena)
    t:begin(0, PHASE_ATTACK)
    pick(t, HINT_ATTACK_LRIG, center)
    if ena == 2 then
      pick(t, HINT_GUARD, g)
      pick(t, HINT_PAY_ENA, table.unpack(t:cards(1, "ena")))
      t:expect(t:wait(HINT_ENA_CHARGE) and t:turn_player() == 1, "다음 턴의 에나 페이즈")
      t:expect(t:is_in(g, 1, "trash") and t:count(1, "ena") == 0 and t:count(1, "life_cloth") == 5, "에나 2장을 내고 가드")
    else
      t:expect(t:wait(HINT_MAIN))
      t:expect(t:is_in(g, 1, "hand") and t:count(1, "life_cloth") == 4, "낼 에나가 없으면 가드할 수 없다")
    end
  end
end)

-- ── 039 サタン ──

case("P01-039: 덱·트래시의 레벨 2·3 시그니는 기본 레벨 1, 장의 시그니는 그대로", "WXDi-P01-039 FAQ 1·2", function(t)
  p01(t)
  t:put(N["039"], 0, "signi_center")
  t:card{cid = 110, power = 1000, level = 3, color = COLOR_BLUE}
  local d, tr, f = t:put(110, 0, "main_deck"), t:put(110, 0, "trash"), t:put(110, 0, "signi_left")
  t:expect(t:level(d) == 1 and t:level(tr) == 1 and t:level(f) == 3)
end)

-- ── 040 ロビンフッド ──

case("P01-040: 어택 페이즈 개시 때 뒷면으로 하고, 턴 종료 시 빈 존이면 앞면으로(새로 나온 것이 아니다)", "WXDi-P01-040 FAQ 2·3", function(t)
  p01(t)
  local r = t:put(N["040"], 0, "signi_center")
  local x = t:put(FILL, 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  pick(t, HINT_TARGET, x)
  pick(t, HINT_SCRIPT, 1)
  t:expect(t:wait(HINT_ATTACK_SIGNI) or t:wait(HINT_ATTACK_LRIG))
  t:expect(t:layer(0, "signi_left", 3) == x, "뒷면")
  t:expect(t:wait(HINT_MAIN) and t:turn_player() == 1)
  t:expect(t:layer(0, "signi_left", 3) == nil and t:is_in(x, 0, "signi_left"), "앞면")
end)

-- ── 046 チョウウン ──

case("P01-046: 상대 턴에 상대의 레벨 2 이하 시그니 효과의 대상이 되지 않는다", "WXDi-P01-046 FAQ 1", function(t)
  for _, lv in ipairs{2, 3} do
    p01(t)
    local ch = t:put(N["046"], 0, "signi_center")
    local other = t:put(FILL, 0, "signi_left")
    t:card{cid = 111, power = 1000, level = lv, color = COLOR_RED}
    t:script(111, ON_PLAY)
    local s = t:put(111, 1, "hand")
    main(t, 1)
    t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
    t:expect(t:wait(HINT_TARGET))
    local o = t:request().options
    local has = false
    for _, c in ipairs(o) do if c == ch then has = true end end
    t:expect(has == (lv == 3), "레벨 " .. lv)
  end
end)

-- ── 034 リーブラー ──

case("P01-034: 레벨 1이 2장 이상 트래시에 가면 이 턴 상대 시그니는 바니시되면 트래시로", "WXDi-P01-034 FAQ 2", function(t)
  p01(t)
  local l = t:put(N["034"], 0, "signi_center")
  t:fill(FILL, 0, "main_deck", 4)
  t:put(FILL, 0, "ena")
  local o = t:put(OPP, 1, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, l)))
  pick(t, HINT_PAY_ENA, t:cards(0, "ena")[1])
  t:expect(t:wait(HINT_MAIN))
  t:single(o, EFFECT_UPDATE_POWER, -3000, 0)
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:is_in(o, 1, "trash"), "파워 0 룰 바니시도 트래시로")
end)

-- ── 041 クイン ──

case("P01-041: 상대 시그니 2체의 자리를 바꾸면 －2000은 1번", "WXDi-P01-041 FAQ 1·2", function(t)
  p01(t)
  t:put(N["041"], 0, "signi_center")
  local a, b = t:put(OPP, 1, "signi_left"), t:put(OPP, 1, "signi_right")
  t:begin(0, PHASE_ATTACK)
  pick(t, HINT_TARGET, a, b)
  pick(t, HINT_TARGET, a)
  t:expect(t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:is_in(a, 1, "signi_right") and t:is_in(b, 1, "signi_left"))
  t:expect(t:power(a) + t:power(b) == 4000, "－2000은 1번")
end)

-- ── 028 マドカ//ブレイク ──

case("P01-028: 상대가 패 2장을 버리지 않으면 덱 아래로. 1장뿐이면 고를 수 없다", "WXDi-P01-028 FAQ 1", function(t)
  for _, n in ipairs{2, 1} do
    p01(t, {"WXDi-D01-004", "WXDi-P01-027", "WXDi-D01-005"})
    local g = t:put(N["028"], 0, "lrig_deck")
    t:fill(FILL, 0, "ena", 2)
    t:fill(FILL, 1, "hand", n)
    local o = t:put(OPP, 1, "signi_center")
    main(t)
    t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
    pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena")))
    pick(t, HINT_TARGET, o)
    if n == 2 then
      pick(t, HINT_SCRIPT, 1)
      t:expect(t:wait(HINT_DISCARD))
      t:expect(t:answer(table.unpack(t:cards(1, "hand"))))
    end
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:is_in(o, 1, n == 2 and "signi_center" or "main_deck"))
  end
end)
