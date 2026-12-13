-- WXDi-P00 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- 대상을 하나 고르고 트래시에 두는 효과: 스펠·【出】 시그니
local TO_TRASH = [[
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.SendToTrash(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e1)
end
]]
local SPELL = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
]] .. TO_TRASH
local ON_PLAY = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
]] .. TO_TRASH

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 Lv3 アト＝トレ
local function p00(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 88 do N[("%03d"):format(i)] = t:no(("WXDi-P00-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏羅：宇宙"}}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:card{cid = 102, type = TYPE_SPELL, color = COLOR_RED}
  t:script(102, SPELL)
  t:card{cid = 103, power = 1000, level = 1, color = COLOR_RED}
  t:script(103, ON_PLAY)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs or {"WXDi-D01-004"}) do out[i] = t:put(t:no(no), 0, zones[i]) end
  return table.unpack(out)
end

local function pick(t, hint, ...)
  t:expect(t:wait(hint), "힌트 " .. hint)
  t:expect(t:answer(...))
end

local function pay_all(t) pick(t, HINT_PAY_ENA, table.unpack(t:cards(0, "ena"))) end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- ── 064 カンネイ ──

case("P00-064: 패 4장 이상이면 +3000, 【シャドウ（スペル）】는 스펠의 대상만 막는다", "WXDi-P00-064, 용어집: シャドウ", function(t)
  p00(t)
  local k = t:put(N["064"], 0, "signi_center")
  local other = t:put(FILL, 0, "signi_left")
  t:fill(FILL, 0, "hand", 4)
  local sp = t:put(102, 1, "hand")
  local sg = t:put(103, 1, "hand")
  t:expect(t:power(k) == 13000)
  main(t, 1)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(t:wait(HINT_TARGET))
  local o = t:request().options
  t:expect(#o == 1 and o[1] == other, "스펠은 カンネイ를 대상으로 할 수 없다")
  t:expect(t:answer(other))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, sg, "signi_left")))
  t:expect(t:wait(HINT_TARGET))
  o = t:request().options
  t:expect(#o == 1 and o[1] == k, "시그니의 【出】은 대상으로 할 수 있다")
end)

case("P00-064: 패가 3장이면 +3000도 【シャドウ（スペル）】도 없다", "WXDi-P00-064", function(t)
  p00(t)
  local k = t:put(N["064"], 0, "signi_center")
  t:fill(FILL, 0, "hand", 3)
  local sp = t:put(102, 1, "hand")
  t:expect(t:power(k) == 10000)
  main(t, 1)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(t:wait(HINT_TARGET))
  t:expect(t:request().options[1] == k)
end)


local BLUE, BLACK = 105, 106
local function colors(t)
  t:card{cid = BLUE, power = 1000, level = 1, color = COLOR_BLUE, classes = {"奏羅：宇宙"}}
  t:card{cid = BLACK, power = 1000, level = 1, color = COLOR_BLACK, classes = {"奏羅：宇宙"}}
end

-- ── 001 スーパー・ヘルエスタセイバー ──

case("P00-001: 백·흑 루리그가 있어야 쓴다. 백·흑·무색 시그니를 1장씩", "WXDi-P00-001 FAQ 1·2", function(t)
  for _, ok in ipairs{true, false} do
    -- リゼ(백)·アンジュ(백)·とこ(흑) / とこ 대신 リゼ 0(백)
    p00(t, {"WXDi-D02-04L", "WXDi-D02-05LAT", ok and "WXDi-D02-08LAT" or "WXDi-D02-01LAT"})
    colors(t)
    local piece = t:put(N["001"], 0, "lrig_deck")
    t:fill(FILL, 0, "ena", 2)
    t:card{cid = 111, power = 1000, level = 1, color = 0}
    local w, b, n = t:put(FILL, 0, "trash"), t:put(BLACK, 0, "trash"), t:put(111, 0, "trash")
    main(t)
    local act = t:action(ACT_USE, piece)
    t:expect((act ~= nil) == ok, "조건")
    if ok then
      t:expect(t:answer(act))
      pay_all(t)
      pick(t, HINT_TARGET, w)
      pick(t, HINT_TARGET, b)
      pick(t, HINT_TARGET, n)
      t:expect(t:wait(HINT_MAIN))
      t:expect(t:is_in(w, 0, "hand") and t:is_in(b, 0, "hand") and t:is_in(n, 0, "hand"))
    end
  end
end)

-- ── 012 タウィル＝バースト ──

case("P00-012: 레벨 합계가 상대 센터 레벨(3) 이하가 되도록 고른다", "WXDi-P00-012 FAQ 1", function(t)
  p00(t, {"WXDi-D01-004", "WXDi-D01-006", "WXDi-D01-008"})
  local g = t:put(N["012"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 4)
  t:card{cid = 112, power = 1000, level = 2, color = COLOR_RED}
  t:card{cid = 113, power = 1000, level = 3, color = COLOR_RED}
  local a, b, c = t:put(OPP, 1, "signi_left"), t:put(112, 1, "signi_center"), t:put(113, 1, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
  pay_all(t)
  t:expect(t:wait(HINT_TARGET))
  t:expect(not t:answer(a, c), "1+3 = 4는 안 된다")
  t:expect(t:answer(a, b))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(a, 1, "ena") and t:is_in(b, 1, "ena") and t:is_in(c, 1, "signi_right"))
end)

-- ── 015 ウムル＝トレ ──

case("P00-015: 【出】 상대 시그니 존 하나를 지우고, 그 카드는 트래시로", "WXDi-P00-015 FAQ 2·4", function(t)
  p00(t, {"WXDi-P00-014"})
  colors(t)
  local g = t:put(N["015"], 0, "lrig_deck")
  t:fill(BLUE, 0, "ena", 2)
  local o = t:put(OPP, 1, "signi_center")
  t:begin(0, PHASE_GROW)
  pick(t, HINT_GROW, g)
  pay_all(t)
  t:expect(t:wait(HINT_ZONE))
  local opts = t:request().options
  t:expect(#opts == 3)
  t:expect(t:answer(opts[2]))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(o, 1, "trash"))
end)

case("P00-015: 【チーム起】 시그니가 있는 존으로는 옮길 수 없다", "WXDi-P00-015 FAQ 2", function(t)
  local center = p00(t, {"WXDi-P00-015", "WXDi-D01-001", "WXDi-D01-005"})
  local a = t:put(FILL, 0, "signi_left")
  t:put(FILL, 0, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, center)))
  pick(t, HINT_TARGET, a)
  t:expect(t:wait(HINT_ZONE))
  t:expect(#t:request().options == 1, "빈 존만")
  t:expect(t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(a, 0, "signi_right"))
end)

-- ── 018 ウムル＝クリアー ──

case("P00-018: 내 패 0장이면 1장 뽑고, 상대는 버린 수 −1장", "WXDi-P00-018 FAQ 1", function(t)
  p00(t, {"WXDi-D01-004", "WXDi-D01-009", "WXDi-D01-005"})
  local g = t:put(N["018"], 0, "lrig_deck")
  t:fill(FILL, 1, "hand", 3)
  main(t)
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:count(0, "hand") == 1 and t:count(1, "hand") == 2 and t:count(1, "trash") == 3)
end)

-- ── 023 アト＝リペアー ──

case("P00-023: 다른 클래스 7장이 없으면 1장도 돌리지 않는다", "WXDi-P00-023 FAQ 1·2", function(t)
  for _, n in ipairs{7, 6} do
    p00(t, {"WXDi-D01-004", "WXDi-P00-019", "WXDi-D01-005"})
    local g = t:put(N["023"], 0, "lrig_deck")
    t:fill(FILL, 0, "ena", 3)
    local cls = {"奏像：天使", "精像：天使", "奏像：悪魔", "精像：悪魔", "奏羅：宇宙", "奏械：迷宮", "奏生：水獣"}
    local seven = {}
    for i = 1, n do
      t:card{cid = 120 + i, power = 1000, level = 1, classes = {cls[i]}}
      seven[i] = t:put(120 + i, 0, "trash")
    end
    local life = t:count(0, "life_cloth")
    main(t)
    t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
    pay_all(t)
    if n == 7 then
      t:expect(t:wait(HINT_TARGET))
      t:expect(t:answer(table.unpack(seven)))
    end
    t:expect(t:wait(HINT_MAIN))
    t:expect(not t:saw(HINT_TARGET) or n == 7)
    t:expect(t:count(0, "life_cloth") == life + (n == 7 and 1 or 0))
  end
end)

-- ── 038 パルテノ ──

case("P00-038: 상대 턴에 바니시되면 대신 뒷면, 다음다음 내 메인 페이즈에 앞면으로 하고 상대는 2장 버린다", "WXDi-P00-038 (誤表記 수정 뒤 【常】)", function(t)
  p00(t)
  local pa = t:put(N["038"], 0, "signi_center")
  t:fill(FILL, 1, "hand", 4)
  t:card{cid = 117, power = 20000, level = 1, color = COLOR_RED}
  local atk = t:put(117, 1, "signi_center")
  t:begin(1, PHASE_ATTACK)
  pick(t, HINT_ATTACK_SIGNI, atk)
  pick(t, HINT_SCRIPT, 1)
  t:expect(t:wait(HINT_ATTACK_LRIG))
  t:expect(t:layer(0, "signi_center", 3) == pa, "뒷면으로 존에 남는다")
  local function next_main(p)
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(t:wait(HINT_MAIN) and t:turn_player() == p)
  end
  t:expect(t:wait(HINT_MAIN) and t:turn_player() == 0, "내 턴 1번째")
  t:expect(t:layer(0, "signi_center", 3) == pa, "아직")
  local hand = t:count(1, "hand")
  next_main(1)
  next_main(0)
  t:expect(t:layer(0, "signi_center", 3) == nil and t:is_in(pa, 0, "signi_center"), "앞면")
  t:expect(t:count(1, "hand") == hand, "상대 턴에 2장 뽑고, 앞면이 될 때 2장 버린다")
end)

-- ── 039 アミノサン ──

case("P00-039: 상대 효과의 －는 ＋로, 내 효과의 －는 그대로", "WXDi-P00-039", function(t)
  p00(t)
  local a = t:put(N["039"], 0, "signi_center")
  t:single(a, EFFECT_UPDATE_POWER, -3000, 1)
  t:expect(t:power(a) == 15000)
  t:single(a, EFFECT_UPDATE_POWER, -2000, 0)
  t:expect(t:power(a) == 13000)
end)

-- ── 041 鈴原るる ──

case("P00-041: ＜さんばか＞ 3체면 리프레시해도 라이프가 트래시로 가지 않는다", "WXDi-P00-041 FAQ 2", function(t)
  for _, team in ipairs{true, false} do
    p00(t, team and {"WXDi-D02-04L", "WXDi-D02-05LAT", "WXDi-D02-08LAT"} or {"WXDi-D01-004"})
    colors(t)
    local r = t:put(N["041"], 0, "signi_center")
    t:put(BLACK, 0, "ena")
    t:put(FILL, 0, "ena")
    local life = t:count(0, "life_cloth")
    main(t)
    t:expect(t:answer(t:action(ACT_ABILITY, r)))
    pay_all(t)
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:refreshes(0) == 1, "덱 10장을 모두 트래시에")
    t:expect(t:count(0, "life_cloth") == (team and life or life - 1))
  end
end)

-- ── 053 ホタルマル ──

case("P00-053: 내 턴에 옆 시그니 +3000. 중앙이 지워지면 왼쪽·오른쪽은 옆이 아니다", "WXDi-P00-053 FAQ 1·2", function(t)
  p00(t)
  t:put(N["053"], 0, "signi_right")
  local m, l = t:put(FILL, 0, "signi_center"), t:put(FILL, 0, "signi_left")
  main(t)
  t:expect(t:power(m) == 4000 and t:power(l) == 1000)
  t:remove_zone(0, "signi_center", 1)
  t:expect(t:power(l) == 1000)
end)

-- ── 063 ソラサー ──

case("P00-063: 【出】로 자리를 바꾸면 【自】도 발동해 상대 덱 위를 공개한다", "WXDi-P00-063 FAQ 1", function(t)
  p00(t)
  local x = t:put(FILL, 0, "signi_left")
  local s = t:put(N["063"], 0, "hand")
  local top = t:put(OPP, 1, "main_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_center")))
  pick(t, HINT_TARGET, x)
  pick(t, HINT_SCRIPT, 1)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(s, 0, "signi_left") and t:is_in(x, 0, "signi_center"))
  t:expect(t:cards(1, "main_deck")[1] == top, "상대 덱 맨 아래로")
end)

-- ── 073 ラトナ・プティ ──

case("P00-073: ＜バーチャル＞ 3체 이상이면 －2000, 정한 값은 뒤에 바뀌지 않는다", "WXDi-P00-073 FAQ 1", function(t)
  p00(t)
  local r = t:put(N["073"], 0, "signi_left")
  t:card{cid = 119, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏械：バーチャル"}}
  t:put(119, 0, "signi_center")
  t:card{cid = 107, power = 5000, level = 1, color = COLOR_RED}
  local o = t:put(107, 1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, r)))
  pick(t, HINT_TARGET, o)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:power(o) == 4000, "2체라 －1000")
  t:put(119, 0, "signi_right")
  t:expect(t:power(o) == 4000, "늘어도 그대로")
end)

case("P00-038: 「次の次のあなたのメインフェイズ」는 추가 턴의 메인 페이즈도 센다", "WXDi-P00-038 텍스트(추가 턴도 턴)", function(t)
  p00(t)
  local pa = t:put(N["038"], 0, "signi_center")
  t:card{cid = 117, power = 20000, level = 1, color = COLOR_RED}
  local atk = t:put(117, 1, "signi_center")
  -- 내 첫 메인 페이즈 개시 시에 추가 턴을 얻는 시험 카드
  t:card{cid = 909731, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909731, [[
local s,id=GetID()
function s.initial_effect(c)
  local done
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return not done and Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp) done=true Duel.ExtraTurn(tp) end)
  c:RegisterEffect(e1)
end]])
  t:put(909731, 0, "signi_left")
  t:begin(1, PHASE_ATTACK)
  pick(t, HINT_ATTACK_SIGNI, atk)
  pick(t, HINT_SCRIPT, 1)
  t:expect(t:wait(HINT_ATTACK_LRIG))
  local function next_main(p)
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(t:wait(HINT_MAIN) and t:turn_player() == p)
  end
  t:expect(t:wait(HINT_MAIN) and t:turn_player() == 0, "내 턴 1번째")
  t:expect(t:layer(0, "signi_center", 3) == pa, "아직")
  next_main(0)
  t:expect(t:layer(0, "signi_center", 3) == nil and t:is_in(pa, 0, "signi_center"), "추가 턴(내 2번째 메인 페이즈)에 앞면")
end)
