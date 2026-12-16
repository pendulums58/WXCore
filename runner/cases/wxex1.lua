-- WXEX1 카드 스크립트 케이스. 근거는 카드 텍스트·FAQ(cards.json)

local WS, OPP, LV4 = 200000, 101000, 300100

local function base(t, types)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV4, 4, 11, types or {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  return t:put(LV4, 0, "lrig_center")
end

case("壁面の芸当 グラフィ: 라이프 버스트의 에나 차지로 ＜美巧＞가 놓이면 상대 시그니를 패로", "WXEX1-43 라이프 버스트, AI 대전 seed 5592", function(t)
  base(t)
  local o = t:put(OPP, 1, "signi_center")
  local top = t:put(t:no("WXEX1-43"), 0, "main_deck")
  t:put(t:no("WXEX1-43"), 0, "life_cloth")
  t:begin(1, PHASE_ATTACK)
  t:expect(t:wait(HINT_ATTACK_SIGNI) and t:answer())
  t:expect(t:wait(HINT_ATTACK_LRIG) and t:answer(t:center(1)))
  t:step()
  for _ = 1, 10 do
    local r = t:request()
    if not r or r.hint == HINT_LIFEBURST then break end
    t:expect(t:answer(table.unpack(r.options, 1, r.min)))
    t:step()
  end
  t:expect(t:wait(HINT_LIFEBURST) and t:answer(1))
  t:expect(t:wait(HINT_TARGET) and t:answer(o))
  t:step()
  t:expect(t:is_in(top, 0, "ena"), "덱 위 グラフィ가 에나로")
  t:expect(t:is_in(o, 1, "hand"), "상대 시그니가 패로")
end)

case("コードアンチ ナイトゴン: 레벨이 다른 ＜古代兵器＞ 4장을 고를 수 없으면 묻지 않고 뽑지도 않는다", "WXEX1-47 【出】, AI 대전 seed 933", function(t)
  base(t, {"ウムル"})  -- 한정 조건 ウムル
  for _ = 1, 4 do t:put(t:no("WXEX1-47"), 0, "trash") end
  local h = t:put(t:no("WXEX1-47"), 0, "hand")
  local hand = t:count(0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, h, "signi_left")))
  t:expect(t:wait(HINT_MAIN), "고를 수 없는 선택 요청 없이 메인으로")
  t:expect(t:count(0, "hand") == hand - 1, "뽑지 않는다")
  t:expect(t:count(0, "trash") == 4, "트래시 그대로")
end)

-- 메인 페이즈에 한 번 쓰는 【起】 하나를 가진 센터 루리그(효과 검사용)
local function acting_lrig(t, level, types, body)
  t:card{cid = 300200, type = TYPE_LRIG, level = level, limit = 12, lrig_types = types, color = COLOR_WHITE}
  t:script(300200, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_LRIG)
  e1:SetOperation(function(e,tp) ]] .. body .. [[ end)
  c:RegisterEffect(e1)
end]])
  t:move(t:center(0), 0, "lrig_trash")
  return t:put(300200, 0, "lrig_center")
end

case("天驚の轟拳: ②ドライブ状態의 ＜乗機＞를 배니시하고 덱에서 ＜乗機＞ 1장을 패에", "WXEX1-63 ②, 사용자 제보(서치에서 오류)", function(t)
  base(t)
  t:card{cid = 300201, power = 5000, level = 1, classes = {"精武：乗機"}, color = COLOR_RED}
  local l = acting_lrig(t, 4, {"レイラ"}, "Duel.Ride(Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):GetFirst())")
  local j = t:put(300201, 0, "signi_left")
  local found = t:put(300201, 0, "main_deck")
  local sp = t:put(t:no("WXEX1-63"), 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN) and t:answer(t:action(ACT_ABILITY, l, 0)))
  t:expect(t:wait(HINT_MAIN) and t:drive(j))
  t:expect(t:answer(t:action(ACT_USE, sp, 0)))
  t:expect(t:wait(HINT_MODE) and t:answer(1))
  t:expect(t:wait(HINT_TARGET) and t:answer(j))
  t:expect(t:wait(HINT_SELECT))
  t:expect(#t:request().options == 1 and t:request().min == 0)
  t:expect(t:answer(found))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(j, 0, "ena") and t:is_in(found, 0, "hand") and t:can_see(1, found), "배니시하고 공개해서 패에")
end)

case("コードメイズ ラビュリン: 내 효과로 시그니가 이동하면 상대 시그니 1체가 턴 종료 시까지 능력을 잃는다", "WXEX1-55 【自】《ターン１回》", function(t)
  base(t)
  local l = acting_lrig(t, 4, {"イオナ"}, [[
    local tc=Duel.GetMatchingGroup(function(x) return x:GetLevel()==1 end,tp,LOCATION_SZONE,0,nil):GetFirst()
    Duel.MoveSigni(tc,Duel.SelectZone(tp,Duel.GetSigniZones(tp)))]])
  t:put(t:no("WXEX1-55"), 0, "signi_left")
  t:put(WS, 0, "signi_center")
  t:card{cid = 300202, power = 1000, level = 1, color = COLOR_RED}
  t:script(300202, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_LANCER)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
end]])
  local o = t:put(300202, 1, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN) and t:keyword(o, EFFECT_LANCER))
  t:expect(t:answer(t:action(ACT_ABILITY, l, 0)))
  t:expect(t:wait(HINT_ZONE) and t:answer(t:request().options[3]))
  t:expect(t:wait(HINT_TARGET) and t:answer(o))
  t:expect(t:wait(HINT_MAIN) and not t:keyword(o, EFFECT_LANCER), "능력을 잃었다")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_MAIN) and t:request().player == 1 and t:keyword(o, EFFECT_LANCER), "턴이 끝나면 돌아온다")
end)

case("深淵との契約 ジルドレイ: 상대 루리그 트래시의 아츠를 쓰면 체크 존에서 제외된다", "WXEX1-46 【出】 3번째 능력", function(t)
  base(t)
  acting_lrig(t, 5, {"ウリス"}, "")
  t:card{cid = 300203, type = TYPE_ARTS, timing = TIMING_MAIN, color = COLOR_BLACK}
  t:script(300203, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = 300204, power = 1000, level = 1, color = COLOR_BLACK}
  local arts = t:put(300203, 1, "lrig_trash")
  t:fill(300204, 0, "ena", 2)
  local h = t:put(t:no("WXEX1-46"), 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN) and t:answer(t:action(ACT_PLAY, h, "signi_left")))
  -- 두 【出】 중 아츠 쪽만 쓴다: 다른 하나는 대상이 없다
  for _ = 1, 20 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then break end
    if r.hint == HINT_TARGET and #r.options > 0 then t:expect(t:answer(r.options[1]))
    elseif r.hint == HINT_USE_TRIGGER then t:expect(t:answer(1))
    else t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 0)))) end
  end
  t:expect(t:count(0, "hand") == 1, "아츠의 효과로 1장 뽑았다")
  t:expect(t:at(arts) == "exclude", "루리그 트래시가 아니라 제외: " .. tostring(t:at(arts)))
end)
