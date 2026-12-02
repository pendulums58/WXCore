-- WXEX2 케이스. 근거는 용어집과 카드별 FAQ(cards.json)

local LV4, CHEER, OPP, BIG, LV3 = 300100, 300200, 101000, 101600, 300201

local function base(t)
  t:start{seed = 1}
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(BIG, 20000, COLOR_RED, 1)
  t:signi(LV3, 1000, COLOR_WHITE, 3)
  -- 【出】：このシグニをチアガールにする。 장을 떠나면 기록
  t:card{cid = CHEER, power = 5000, color = COLOR_WHITE, level = 4}
  t:script(CHEER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e) cheer_ok=Duel.Cheer(e:GetHandler()) cheer_plays=(cheer_plays or 0)+1 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetCode(EVENT_LEAVE_FIELD)
  e2:SetOperation(function() cheer_left=true end)
  c:RegisterEffect(e2)
end]])
  t:fill(LV3, 0, "main_deck", 10)
  t:fill(OPP, 1, "main_deck", 10)
  t:fill(LV3, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  return t:put(LV4, 0, "lrig_center")
end

case("チアガールにする: 치어 존으로 옮기고 장을 떠나지도 새로 나오지도 않는다. 이미 있으면 못 옮긴다", "용어집: チアゾーン 2, FAQ", function(t)
  base(t)
  local a = t:put(CHEER, 0, "hand")
  local b = t:put(CHEER, 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, a, "signi_left")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(a, 0, "cheer") and t:global("cheer_ok") == true, "치어 존으로")
  t:expect(t:global("cheer_plays") == 1 and t:global("cheer_left") == nil, "【出】 다시 안 나오고 장을 떠난 것도 아니다")
  t:expect(t:answer(t:action(ACT_PLAY, b, "signi_left")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(b, 0, "signi_left") and t:global("cheer_ok") == false, "치어 존이 차 있으면 그대로")
end)

case("치어 존의 시그니는 리미트에 들지 않는다(레벨은 본다)", "용어집: チアゾーン 3", function(t)
  base(t)
  t:put(CHEER, 0, "cheer")
  t:put(CHEER, 0, "signi_left")
  t:put(CHEER, 0, "signi_center")
  local h = t:put(LV3, 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:action(ACT_PLAY, h, "signi_right") ~= nil, "4+4+3=11: 치어의 4는 세지 않는다")
end)

case("치어 존의 시그니는 상대 시그니 존 하나를 골라 어택한다. 비어 있으면 아무 일도 없다", "용어집: チアゾーン 4", function(t)
  for _, pick in ipairs{1, 2} do
    base(t)
    local c = t:put(CHEER, 0, "cheer")
    local o = t:put(OPP, 1, "signi_left")
    t:begin(0, PHASE_ATTACK)
    t:expect(t:wait(HINT_ATTACK_SIGNI))
    t:expect(t:answer(c))
    t:expect(t:wait(HINT_ZONE) and #t:request().options == 3, "상대 시그니 존 3개")
    t:expect(t:answer(t:request().options[pick]))
    t:wait(HINT_ATTACK_LRIG)
    t:expect(t:count(1, "life_cloth") == 5, "직접 어택하지 않는다")
    if pick == 1 then
      t:expect(t:is_in(o, 1, "ena"), "고른 존의 시그니와 배틀")
    else
      t:expect(t:is_in(o, 1, "signi_left"), "빈 존: 아무 일도 없다")
    end
  end
end)

case("상대 시그니가 어택해도 치어 존의 시그니와는 배틀하지 않는다", "용어집: チアゾーン 4", function(t)
  base(t)
  t:put(CHEER, 0, "cheer")
  local a = t:put(BIG, 1, "signi_right")
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:answer(a))
  t:wait(HINT_ATTACK_LRIG)
  t:expect(t:count(0, "life_cloth") == 4 and t:count(0, "cheer") == 1, "정면이 비어 대미지, 치어는 그대로")
end)

-- 실카드
local function real(t, types)
  t:start{db = true, seed = 1}
  t:lrig(LV4, 4, 11, types, COLOR_WHITE)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(LV3, 1000, COLOR_WHITE, 3)
  t:fill(LV3, 0, "main_deck", 10)
  t:fill(OPP, 1, "main_deck", 10)
  t:fill(LV3, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  return t:put(LV4, 0, "lrig_center")
end

-- 다음 메인·어택 창까지. 「〜してもよい」는 한다
local function proceed(t, stop)
  t:step()
  for _ = 1, 40 do
    local r = t:request()
    if not r or r.hint == stop then return r end
    if (r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER) and #r.options == 2 and r.options[1] == 0 then t:expect(t:answer(1))
    else t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))) end
    t:step()
  end
end

case("極槍 グングニレ: 【出】《白》을 내면 치어 존으로", "WXEX2-28 FAQ 1(용어집: チアゾーン)", function(t)
  real(t, {"タマ"})
  local g = t:put(t:no("WXEX2-28"), 0, "hand")
  t:put(t:no("WX01-100"), 0, "ena")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, g, "signi_center")))
  t:expect(proceed(t, HINT_MAIN))
  t:expect(t:is_in(g, 0, "cheer"), "치어 존: " .. tostring(t:at(g)))
end)

case("並英の規則 ホウジンザン: 치어 존의 시그니가 어택하면 【ランサー】", "WXEX2-71 FAQ 2", function(t)
  real(t, {"ママ"})
  t:put(t:no("WXEX2-71"), 0, "signi_left")
  local a = t:put(LV3, 0, "cheer")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:answer(a))
  t:expect(proceed(t, HINT_ATTACK_SIGNI))
  t:expect(t:keyword(a, EFFECT_LANCER), "치어 존에는 정면이 없다")
end)

case("神性なる極門 ウトゥルス: 장의 《ウムル》 키(奏楽の鍵主 ウムル)를 아래에 두고 タウィル 레벨 4에서 그로우", "WXEX2-03 【グロウ】, 사용자 보고 2026-12-03(카드군에 鍵主 ウムル가 빠져 있었다)", function(t)
  t:start{db = true, seed = 1}
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(OPP, 0, "main_deck", 10)
  t:fill(OPP, 1, "main_deck", 10)
  t:fill(OPP, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  local lc = t:put(6037, 0, "lrig_center")  -- 開きし者 タウィル＝フィーラ(레벨 4)
  local key = t:put(1757, 0, "key")         -- 奏楽の鍵主 ウムル
  local u = t:put(6116, 0, "lrig_deck")      -- 神性なる極門 ウトゥルス
  t:begin(0, PHASE_GROW)
  t:expect(t:wait(HINT_GROW), "그로우 요청")
  t:expect(t:answer(u), "ウトゥルス로 그로우")
  t:step()
  local r = t:request()
  if r and r.hint == HINT_SELECT then t:expect(t:answer(key)) t:step() end
  t:expect(t:is_in(u, 0, "lrig_center"), "그로우함")
  local under = t:under(u)
  local found = false
  for _, c in ipairs(under) do if c == key then found = true end end
  t:expect(found, "키가 아래에")
end)
