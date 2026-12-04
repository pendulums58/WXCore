-- WXDi-P04 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 WXDi-D01-004
local function p04(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 93 do N[("%03d"):format(i)] = t:no(("WXDi-P04-%03d"):format(i)) end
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

-- 메인으로 돌아올 때까지 요청에 답한다(고르기는 첫 후보, 예/아니오는 yes)
local function drive(t, yes)
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then return true end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER then t:answer(yes == false and 0 or 1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  return false
end

local function has(list, x)
  for _, v in ipairs(list) do if v == x then return true end end
  return false
end

-- ── 【ソウル】 013 デウス・スリー / 011 デウス・ワン / 042 スチームパンク ──

case("P04-013: 루리그 아래의 카드를 시그니의 【ソウル】로 붙이면 그 시그니가 능력을 얻고, 시그니가 떠나면 【ソウル】은 루리그 트래시로", "용어집: ソウル, ルール処理 11", function(t)
  local center = p04(t, {"WXDi-P04-013"})
  local soul = t:put(N["011"], 0, "lrig_deck")
  t:put_under(soul, center)
  local sig = t:put(FILL, 0, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, center, 0)))
  t:expect(t:wait(HINT_TARGET) and t:answer(sig))
  t:expect(drive(t))
  t:expect(#t:under(center) == 0, "아래에서 떠났다")
  t:expect(not t:is_in(soul, 0, "lrig_deck") and not t:is_in(soul, 0, "lrig_trash"), "시그니에 붙어 있다")
  t:expect(has(t:granted(sig), N["011"] * 32), "デウス・ワン의 【自】를 얻는다")
  -- 1체에 1장까지: 붙일 시그니가 없으면 【起】를 쓸 수 없다
  t:put_under(t:put(N["012"], 0, "lrig_deck"), center)
  t:expect(t:action(ACT_ABILITY, center, 0) == nil, "【ソウル】이 붙은 시그니에는 더 붙일 수 없다")
  t:move(sig, 0, "trash")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_ENA_CHARGE) and t:turn_player() == 1)
  t:expect(t:is_in(soul, 0, "lrig_trash"), "붙어 있던 시그니가 떠나면 루리그 트래시")
end)

case("P04-042: 내 턴에 루리그 아래의 카드가 옮겨지면 《無》를 내고 상대 시그니 －8000(턴 1회)", "WXDi-P04-042 FAQ 1", function(t)
  local center = p04(t, {"WXDi-P04-013"})
  t:put_under(t:put(N["011"], 0, "lrig_deck"), center)
  t:put(N["042"], 0, "signi_left")
  local sig = t:put(FILL, 0, "signi_center")
  t:card{cid = 112, power = 12000, level = 3, color = COLOR_RED}
  local o = t:put(112, 1, "signi_center")
  t:fill(FILL, 0, "ena", 1)
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, center, 0)))
  t:expect(t:wait(HINT_TARGET) and t:answer(sig))
  t:expect(drive(t))
  t:expect(t:power(o) == 2000, "－8000, 그리고 デウス・スリー의 【常】로 【ソウル】이 붙은 시그니의 정면 －2000")
  t:expect(t:count(0, "ena") == 0, "《無》를 냈다")
end)

-- ── 001 ホワイトヘブン ──

case("P04-001: 상대 시그니가 1체면 둘 다 그것을 대상으로 하지만 먼저 트래시에 놓여 패로 돌아가지 않는다", "WXDi-P04-001 FAQ 1", function(t)
  p04(t, {"", "", ""})
  t:card{cid = 131, type = TYPE_LRIG, level = 0, color = COLOR_WHITE, lrig_types = {"アキノ"}}
  t:card{cid = 132, type = TYPE_LRIG, level = 0, color = COLOR_WHITE, lrig_types = {"ヒラナ"}}
  t:card{cid = 133, type = TYPE_LRIG, level = 0, color = COLOR_RED, lrig_types = {"レイ"}}
  t:put(131, 0, "lrig_center")
  t:put(132, 0, "lrig_assist_left")
  t:put(133, 0, "lrig_assist_right")
  local piece = t:put(N["001"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 3)
  local o = t:put(OPP, 1, "signi_center")
  local hand = t:count(1, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, piece)))
  t:expect(drive(t))
  t:expect(t:is_in(o, 1, "trash") and t:count(1, "hand") == hand)
end)

-- ── 035 羅輝石 アレキサンドライト ──

case("P04-035: 다른 시그니가 효과로 【アサシン】을 얻으면 《赤》《無》를 내고 이 시그니도 얻는다", "WXDi-P04-035 FAQ 1", function(t)
  p04(t)
  local a = t:put(N["035"], 0, "signi_left")
  local other = t:put(FILL, 0, "signi_center")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
  t:script(111, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetCode()==100 end,tp,LOCATION_SZONE,0,nil):Iter() do aux.GrantKeyword(e,x,EFFECT_ASSASSIN) end
  end)
  c:RegisterEffect(e1)
end
]])
  local s = t:put(111, 0, "hand")
  t:card{cid = 113, power = 1000, level = 1, color = COLOR_RED}
  t:fill(113, 0, "ena", 2)
  main(t)
  t:expect(not t:keyword(a, EFFECT_ASSASSIN))
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_right")))
  t:expect(drive(t))
  t:expect(t:keyword(other, EFFECT_ASSASSIN) and t:keyword(a, EFFECT_ASSASSIN), "둘 다 【アサシン】")
  t:expect(t:count(0, "ena") == 0, "《赤》《無》를 냈다")
end)

-- ── 048 聖将 ギエン ──

case("P04-048: 중앙 시그니 존에 있으면 상대 레벨 3 시그니의 능력으로 대상이 되지 않는다(레벨 2는 된다)", "WXDi-P04-048 FAQ 1", function(t)
  for _, lv in ipairs{3, 2} do
    p04(t)
    local g = t:put(N["048"], 0, "signi_center")
    local side = t:put(FILL, 0, "signi_left")
    t:card{cid = 111, power = 1000, level = lv, color = COLOR_RED}
    t:script(111, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  c:RegisterEffect(e1)
end
]])
    local s = t:put(111, 1, "hand")
    main(t, 1)
    t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
    t:expect(t:wait(HINT_TARGET))
    local opts = t:request().options
    t:expect(has(opts, side))
    t:expect(has(opts, g) == (lv ~= 3), "레벨 " .. lv)
  end
end)
