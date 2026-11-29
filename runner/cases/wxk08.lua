-- WXK08 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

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

case("エース・スパイク: 키를 장에서 루리그 트래시에 두면 상대 시그니 1체를 트래시에", "WXK08-010", function(t)
  base(t)
  local a = t:put(t:no("WXK08-010"), 0, "lrig_deck")
  local k = t:put(t:no("WXK06-011"), 0, "key")
  t:put(MID, 1, "signi_left")
  t:put(MID, 1, "signi_center")
  t:put(WS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_PRE_ATTACK))
  use(t, a)
  next_window(t)
  t:expect(t:is_in(k, 0, "lrig_trash"), "키는 루리그 트래시")
  t:expect(#t:cards(1, "trash") == 1, "상대 시그니 1체 트래시 " .. #t:cards(1, "trash"))
end)

-- ── 2체 【ライズ】 ──

case("弩書　ザ・ロウ: 시그니 2체 위에만 낼 수 있고, 둘 다 낸 존에 겹쳐 밑에 둔다", "WXK08-031, WX16-027 FAQ 1, 용어집: ライズ", function(t)
  base(t)
  local law = t:put(t:no("WXK08-031"), 0, "hand")
  t:put(WS, 0, "signi_left")
  main(t)
  t:expect(t:action(ACT_PLAY, law, "signi_left") == nil, "1체뿐이면 못 낸다")
  base(t)
  law = t:put(t:no("WXK08-031"), 0, "hand")
  t:put(WS, 0, "signi_left")
  local b = t:put(MID, 0, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, law, "signi_left")))
  t:expect(t:wait(HINT_SELECT) and t:request().source == law, "나머지 소재를 고른다")
  local o = t:request().options
  t:expect(#o == 1 and o[1] == b)
  t:expect(t:answer(b))
  t:expect(t:wait(HINT_MAIN))
  local u = t:under(law)
  t:expect(t:is_in(law, 0, "signi_left") and #u == 2 and #t:cards(0, "signi_center") == 0, "둘 다 밑에")
end)

case("弩書　ザ・ロウ: 효과로 낼 때도 2체 위(존을 고른 뒤 나머지 소재)", "용어집: ライズ(効果によって場に出す場合も同様)", function(t)
  base(t, {setup = function()
    t:card{cid = 909001, power = 1000, color = COLOR_WHITE, level = 1}
    t:script(909001, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(function(x) return x:GetCode()==398 end,tp,LOCATION_HAND,0,nil):GetFirst()
    if h then put_ok=Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e1)
end]])
  end})
  local law = t:put(t:no("WXK08-031"), 0, "hand")
  local a = t:put(WS, 0, "signi_left")
  local x = t:put(909001, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, x, "signi_center")))
  t:expect(t:wait(HINT_ZONE), "낼 존")
  t:expect(#t:request().options == 2, "어느 쪽 위든")
  t:expect(t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_SELECT) and #t:request().options == 1)
  t:expect(t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_MAIN))
  local on = #t:cards(0, "signi_left") + #t:cards(0, "signi_center")
  t:expect(t:global("put_ok") == true and #t:under(law) == 2 and on == 1, "둘 다 밑에")
end)
