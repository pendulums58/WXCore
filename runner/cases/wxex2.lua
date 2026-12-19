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

-- 天界の花嫁 アルフォウ(c6136): 【常】 상대 센터 루리그의 루리그 타입을 얻는다. 메인 페이즈 액션 목록을 만들 때 시험 시그니가 양쪽 센터의 타입 수를 적는다
local PROBE = 300300
local function alfou(t, opp_center)
  t:start{db = true, seed = 1}
  t:card{cid = PROBE, power = 1000, color = COLOR_BLACK, level = 1}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    local a=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local b=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    N_MINE=#a:GetLrigTypes() N_OPP=#b:GetLrigTypes()
    MINE_TAMA=a:IsLrigType(LRIG_TAMA)
    return false
  end)
  c:RegisterEffect(e1)
end]])
  t:fill(PROBE, 0, "main_deck", 10)
  t:fill(PROBE, 1, "main_deck", 10)
  t:fill(PROBE, 0, "life_cloth", 5)
  t:fill(PROBE, 1, "life_cloth", 5)
  t:put(6136, 0, "lrig_center")
  t:put(opp_center, 1, "lrig_center")
  t:put(PROBE, 0, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN), "메인 페이즈 행동 요청")
end

case("天界の花嫁 アルフォウ: 상대 센터가 ＜タマ＞면 ＜タマ＞를 더 얻는다", "WXEX2-23 FAQ 1", function(t)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  alfou(t, LV4)
  t:expect(t:global("N_MINE") == 2 and t:global("MINE_TAMA") == true, "＜アルフォウ＞·＜タマ＞")
end)

case("天界の花嫁 アルフォウ 미러: 서로 ＜アルフォウ＞만(이미 가진 타입은 또 얻어도 그대로), 값 계산이 끝없이 돌지 않는다", "WXEX2-23 FAQ 1, 사용자 결정 2026-12-08, 학습 실패 판(ai/reports/failures.md)", function(t)
  alfou(t, 6136)
  t:expect(t:global("N_MINE") == 1 and t:global("N_OPP") == 1, "둘 다 타입 1개")
end)

case("レイラ＝オーバードライブ: 【起】 모든 ＜乗機＞에 타고 【ダブルクラッシュ】, 탄 채로 어택하고 가드할 수 없다", "WXEX2-11, 용어집: ドライブ状態, 사용자 제보(전체 라이드)", function(t)
  for _, ridden in ipairs{false, true} do  -- 메인 페이즈에 【ライド】를 먼저 썼는가
    t:start{db = true, seed = 1}
    t:card{cid = 300301, power = 5000, level = 1, classes = {"精武：乗機"}, color = COLOR_RED}
    t:signi(300302, 1000, COLOR_RED, 1)
    for p = 0, 1 do
      t:fill(300302, p, "main_deck", 15)
      t:fill(300302, p, "life_cloth", 7)
    end
    t:put(t:no("WXEX2-11"), 1, "lrig_center")
    t:put(t:no("WX01-099"), 1, "hand")
    local l = t:put(t:no("WXEX2-11"), 0, "lrig_center")
    local a, b, x = t:put(300301, 0, "signi_left"), t:put(300301, 0, "signi_center"), t:put(300302, 0, "signi_right")
    t:add_coin(0, 1)
    if ridden then
      t:begin(0, PHASE_MAIN)
      t:expect(t:wait(HINT_MAIN) and t:answer(t:action(ACT_ABILITY, l, 0)))
      t:expect(t:wait(HINT_TARGET) and t:answer(a))
      t:expect(t:wait(HINT_MAIN) and t:drive(a) and not t:drive(b))
      t:expect(t:answer(t:action(ACT_END)))
    else
      t:begin(0, PHASE_ATTACK)
    end
    t:expect(t:wait(HINT_PRE_ATTACK) and t:answer(t:action(ACT_ABILITY, l, 0)), "어택 페이즈에 쓸 수 있다")
    t:expect(t:wait(HINT_PRE_ATTACK))
    t:expect(t:coins(0) == 0)
    t:expect(t:drive(l) and t:drive(a) and t:drive(b) and not t:drive(x), "모든 ＜乗機＞에 탄다")
    t:expect(t:keyword(a, EFFECT_DOUBLE_CRUSH) and t:keyword(b, EFFECT_DOUBLE_CRUSH) and not t:keyword(x, EFFECT_DOUBLE_CRUSH))
    t:expect(t:wait(HINT_ATTACK_SIGNI) and t:answer(a))
    t:expect(t:wait(HINT_ATTACK_SIGNI) and t:count(1, "life_cloth") == 5, "더블 크러시")
    t:expect(t:answer())
    t:expect(t:wait(HINT_ATTACK_LRIG) and t:answer(l), "탄 채로 어택")
    t:wait(HINT_MAIN)
    t:expect(not t:saw(HINT_GUARD) and t:count(1, "life_cloth") == 4, "가드할 수 없다")
  end
end)

case("悲劇の駄姫　グズ子: 【起】는 고르지 않으면 발동하지 않는다. ダイレクト를 쓴 턴만 대미지 때 20장", "WXEX2-27, FAQ 1, 사용자 제보(어택 페이즈 【起】가 저절로 켜진다)", function(t)
  for _, direct in ipairs{false, true} do
    t:start{db = true, seed = 1}
    t:card{cid = 300301, power = 5000, level = 1, classes = {"精武：遊具"}, color = COLOR_BLACK}
    t:signi(300302, 1000, COLOR_BLACK, 1)
    for p = 0, 1 do
      t:fill(300302, p, "main_deck", 30)
      t:fill(300302, p, "life_cloth", 7)
      t:fill(300302, p, "ena", 2)
    end
    t:put(t:no("WXEX2-27"), 1, "lrig_center")
    local l = t:put(t:no("WXEX2-27"), 0, "lrig_center")
    local a = t:put(300301, 0, "signi_left")
    local o = t:put(300302, 1, "signi_left")  -- a의 정면이 아니다
    t:add_coin(0, 1)
    t:begin(0, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    if direct then
      t:expect(t:answer(t:action(ACT_ABILITY, l, 0)) and t:wait(HINT_MAIN))
    end
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(t:wait(HINT_PRE_ATTACK) and t:action(ACT_ABILITY, l, 0), "내 어택 페이즈에 쓸 수 있다")
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(t:wait(HINT_DEFENSE) and t:request().player == 1 and t:answer(t:action(ACT_END)), "상대도 물어본다")
    t:expect(t:wait(HINT_ATTACK_SIGNI))
    t:expect(t:is_in(a, 0, "signi_left") and t:is_in(o, 1, "signi_left") and t:count(0, "ena") == 2, "쓰지 않으면 아무 일도 없다")
    t:expect(t:answer(a))
    t:wait(HINT_ATTACK_LRIG)
    t:expect(t:count(1, "life_cloth") == 6)
    t:expect(t:count(1, "trash") == (direct and 20 or 0), "트래시 " .. t:count(1, "trash"))
  end
end)

-- ── 능력을 서로 주는 시그니가 여럿일 때의 계산량 ──

case("WXEX1-31: シェムハザ 3체와 치어의 천사가 있어도 값 계산이 폭발하지 않는다", "사용자 제보 2026-12-17: 리플레이에서 응답 하나에 3.8초(서로의 획득 능력을 되물었다)", function(t)
  t:start{db = true, seed = 1}
  t:card{cid = 100, power = 1000, level = 1, color = COLOR_WHITE}
  t:fill(100, 0, "main_deck", 5)
  t:fill(100, 1, "main_deck", 5)
  local all = {}
  for p = 0, 1 do
    for _, z in ipairs{"signi_left", "signi_center", "signi_right"} do all[#all + 1] = t:put(t:no("WXEX1-31"), p, z) end
    all[#all + 1] = t:put(t:no("WXEX2-31"), p, "cheer")
  end
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local from = os.clock()
  t:begin(0, PHASE_MAIN)  -- 여기서 서로에게 능력을 준다
  t:expect(t:wait(HINT_MAIN))
  local left = 0
  for _, c in ipairs(all) do if t:is_in(c, 0, "signi_left") or t:is_in(c, 0, "signi_center") or t:is_in(c, 0, "signi_right") then left = left + 1 end end
  t:expect(left == 3, "세 체가 남아 있다: " .. left)
  for _, c in ipairs(all) do t:expect(t:power(c) > 0) end
  t:expect(os.clock() - from < 1, "걸린 시간 " .. os.clock() - from)
end)

case("清心の巫女 ユキ: 【自】《ターン１回》 시그니가 두 번 어택해도 한 번만", "WXEX2-04 FAQ 1·3", function(t)
  real(t, {"タマ"})
  t:put(t:no("WXEX2-04"), 0, "lrig_center")
  local a = t:put(LV3, 0, "signi_left")
  local b = t:put(OPP, 0, "signi_center")
  t:begin(0, PHASE_ATTACK)
  local fired = 0
  for _, x in ipairs{a, b} do
    local moved = false
    t:expect(t:wait(HINT_ATTACK_SIGNI))
    t:expect(t:answer(x))
    t:step()
    for _ = 1, 40 do
      local r = t:request()
      if not r or r.hint == HINT_ATTACK_SIGNI then break end
      -- 첫 물음에는 한 체를 옮겨 본다(옮긴 뒤 다시 묻는 것은 같은 발동 안)
      if r.hint == HINT_REARRANGE and r.player == 0 then
        if not moved then fired = fired + 1; moved = true; t:expect(t:answer(r.options[1])) else t:expect(t:answer()) end
      else t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))) end
      t:step()
    end
  end
  t:expect(fired == 1, "한 턴에 한 번: " .. fired)
end)

case("清心の巫女 ユキ: 다시 배치로 치어 존의 시그니를 빈 시그니 존에만 옮긴다", "WXEX2-04 카드 텍스트, 용어집: チアゾーン 2", function(t)
  real(t, {"タマ"})
  t:put(t:no("WXEX2-04"), 0, "lrig_center")
  local a = t:put(LV3, 0, "signi_left")
  local ch = t:put(LV3, 0, "cheer")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:answer(a))
  t:expect(t:wait(HINT_REARRANGE))
  local r = t:request()
  t:expect(r and r.min == 0 and r.max == 1, "다시 배치 물음")
  t:expect(t:answer(ch))
  t:expect(t:wait(HINT_ZONE))
  local z = t:request()
  t:expect(z and #z.options == 2, "빈 시그니 존 둘만(왼쪽은 차 있다): " .. tostring(z and #z.options))
  t:expect(t:answer(z.options[1]))
  t:expect(t:wait(HINT_REARRANGE))
  t:expect(t:answer())
  t:expect(not t:is_in(ch, 0, "cheer"), "치어 존을 떠나 시그니 존으로: " .. tostring(t:at(ch)))
end)

case("神性なる極門 ウトゥルス: 어택 페이즈에 얻는 【常】 둘은 부여된 능력으로 보이고, ＜天使＞가 떠나면 상대 센터의 능력 상실이 풀린다", "WXEX2-03 FAQ 2(조건은 그때그때), 사용자 제보 2026-12-19(얻은 능력이 카드 정보 창에 안 보임)", function(t)
  t:start{db = true, seed = 1}
  t:card{cid = 300303, power = 1000, level = 1, color = COLOR_WHITE, classes = {"精像：天使"}}
  for p = 0, 1 do
    t:fill(300303, p, "main_deck", 10)
    t:fill(300303, p, "life_cloth", 5)
  end
  local u = t:put(6116, 0, "lrig_center")
  local y = t:put(6117, 1, "lrig_center")   -- 清心の巫女 ユキ
  local angel = t:put(300303, 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK), "어택 페이즈")
  local g = t:granted(u)
  t:expect(#g == 2, "부여된 【常】 둘: " .. #g)
  t:expect(t:card_state(y).flags & 2 ~= 0, "＜天使＞가 있으면 상대 센터는 능력을 모두 잃는다")
  t:move(angel, 0, "trash")
  t:expect(t:card_state(y).flags == 0, "＜天使＞가 떠나면 상실이 풀린다")
end)
