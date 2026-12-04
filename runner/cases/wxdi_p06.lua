-- WXDi-P06 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

local function p06(t)
  t:start{db = true, seed = 1}
  for i = 1, 92 do N[("%03d"):format(i)] = t:no(("WXDi-P06-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏像：武勇"}}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  return t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- ── 040 凶天姫 タマ//メモリア ──

case("P06-040: 내 장과 에나의 시그니는 추가로 흑색을 얻는다", "WXDi-P06-040 FAQ 1", function(t)
  p06(t)
  t:put(N["040"], 0, "signi_center")
  local f = t:put(FILL, 0, "signi_left")
  local e = t:put(FILL, 0, "ena")
  local o = t:put(OPP, 1, "signi_left")
  main(t)
  t:expect(t:color(f) & COLOR_BLACK ~= 0 and t:color(f) & COLOR_WHITE ~= 0, "장: 백 + 흑")
  t:expect(t:color(e) & COLOR_BLACK ~= 0, "에나")
  t:expect(t:color(o) & COLOR_BLACK == 0, "상대 시그니는 아니다")
end)

-- ── 051 紅将 イモコ ──

case("P06-051: 다른 시그니 1체마다 ＋1000(상대 장도 센다)", "WXDi-P06-051 FAQ 1", function(t)
  p06(t)
  local x = t:put(N["051"], 0, "signi_center")
  t:put(FILL, 0, "signi_left")
  t:put(OPP, 1, "signi_left")
  t:put(OPP, 1, "signi_right")
  t:put(FILL, 0, "hand")
  main(t)
  t:expect(t:power(x) == 3000 + 3000, "장의 다른 시그니 3체")
end)

-- ── 034 紅将姫 クーフーリン ──

case("P06-034: 바니시되는 대신 다운하고 아래 카드 1장과 에나 1장을 트래시에 둘 수 있다", "WXDi-P06-034 FAQ 2", function(t)
  p06(t)
  local k = t:put(N["034"], 0, "signi_center")
  local u = t:put(FILL, 0, "trash")
  t:put_under(u, k)
  local e = t:put(FILL, 0, "ena")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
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
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end end)
  c:RegisterEffect(e1)
end
]])
  local s = t:put(111, 1, "hand")
  main(t, 1)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  for _ = 1, 20 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then break end
    if r.hint == HINT_SCRIPT then t:answer(1) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(t:is_in(k, 0, "signi_center") and t:flags(k) & 1 ~= 0, "장에 남아 다운")
  t:expect(t:is_in(u, 0, "trash") and t:is_in(e, 0, "trash"), "아래 카드와 에나를 트래시에")
end)
