-- WX25-P2 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(3자리) → cid
local FILL, GREEN, OPP8 = 100, 101, 102

local function p2(t, opp_deck)
  t:start{db = true, seed = 1}
  for i = 1, 118 do N[("%03d"):format(i)] = t:no(("WX25-P2-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:card{cid = GREEN, power = 1000, level = 1, color = COLOR_GREEN}
  t:signi(OPP8, 8000, COLOR_RED, 2)
  t:fill(FILL, 0, "main_deck", 15)
  if opp_deck ~= false then t:fill(FILL, 1, "main_deck", 15) end
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다. attacker 플레이어는 어택 스텝마다 첫 후보로 어택한다
local function drive(t, want, player, attacker)
  for _ = 1, 160 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if (r.hint == HINT_ATTACK_LRIG or r.hint == HINT_ATTACK_SIGNI) and r.player == attacker and #r.options > 0 then t:answer(r.options[1]) goto next end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- ── Duel.Awaken(c, true) 079 電熱の覚醒 ──

case("P2-079: 「ターン終了時まで」 覚醒状態は 턴이 끝나면 풀린다", "WX25-P2-079 카드 텍스트, FAQ 1", function(t)
  p2(t)
  local x = t:put(N["072"], 0, "signi_center")  -- コードアート　Hットサンドメーカー(＜電機＞)
  local sp = t:put(N["079"], 0, "hand")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(drive(t, HINT_MAIN, 0), "처리 끝")
  t:expect(t:flags(x) & 128 ~= 0, "覚醒状態")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 1), "상대 턴")
  t:expect(t:flags(x) & 128 == 0, "턴 종료 시에 풀렸다")
end)

-- ── EFFECT_REFRESH_LDECK 009 シザー・ハンズ ──

case("P2-009: 바뀐 리프레시는 라이프 대신 루리그 덱 1장을 루리그 트래시에", "WX25-P2-009 카드 텍스트(2025-10-17 수정)", function(t)
  p2(t, false)
  t:card{cid = 909911, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(909911, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_REFRESH_LDECK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  c:RegisterEffect(e1)
end]])
  t:put(909911, 0, "signi_left")
  t:fill(FILL, 1, "trash", 5)
  local l = t:put(t:no("WXDi-D01-003"), 1, "lrig_deck")
  t:begin(0, PHASE_END)
  t:expect(drive(t, HINT_MAIN, 1), "상대 턴(빈 덱에서 드로하기 전에 리프레시)")
  t:expect(t:count(1, "trash") == 0 and t:count(1, "main_deck") > 0, "상대가 리프레시")
  t:expect(t:count(1, "life_cloth") == 5, "라이프는 그대로: " .. t:count(1, "life_cloth"))
  t:expect(t:is_in(l, 1, "lrig_trash"), "루리그 덱 1장이 루리그 트래시에")
end)

-- ── EFFECT_DOUBLE_MINUS 값 3·label 1 103 幻蟲　ヒグラシ ──

case("P2-103: 「あなたの効果によって…３倍」는 그 플레이어의 효과만 3배", "WX25-P2-103 카드 텍스트, FAQ 1", function(t)
  p2(t)
  t:card{cid = 909912, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(909912, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):GetFirst()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_DOUBLE_MINUS)
    e1:SetValue(3)
    e1:SetLabel(1)
    e1:SetOwnerPlayer(tp)
    e1:SetReset(RESET_PHASE+PHASE_END)
    x:RegisterEffect(e1)
    aux.AddPower(e,x,-1000)
  end)
  c:RegisterEffect(e1)
end]])
  local h = t:put(909912, 0, "signi_left")
  local o = t:put(OPP8, 1, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:power(o) == 5000, "－1000이 3배: " .. t:power(o))
end)

-- ── SetCost EFFECT_DAMAGE_SUBSTITUTE + SetTarget 006 ダンシング・ソード ──

case("P2-006: 「シグニによってダメージを受ける場合」 대체는 루리그 어택 데미지에는 묻지 않는다", "WX25-P2-006 카드 텍스트", function(t)
  p2(t)
  t:card{cid = 909913, power = 1000, level = 1, color = COLOR_BLUE}
  t:script(909913, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)
  end)
  c:RegisterEffect(e1)
end]])
  t:put(909913, 1, "signi_left")
  t:put(FILL, 0, "signi_center")
  local hd = t:put(FILL, 1, "hand")
  local hd2 = t:put(FILL, 1, "hand")
  t:begin(0, PHASE_ATTACK)
  t:expect(drive(t, HINT_MAIN, 1, 0), "상대 턴")
  t:expect(t:is_in(hd, 1, "trash") ~= t:is_in(hd2, 1, "trash"), "시그니 데미지 1번만 패로 대신")
  t:expect(t:count(1, "life_cloth") == 4, "루리그 어택 데미지는 받는다: " .. t:count(1, "life_cloth"))
end)

-- ── GUARD_COST_ENA_ALT + SetEnaCost 007 一体分身 ──

case("P2-007: 에나의 《ガードアイコン》 카드로 가드하면 에나 1장을 더 낸다", "WX25-P2-007 카드 텍스트, FAQ 1", function(t)
  p2(t)
  t:card{cid = 909914, power = 1000, level = 1, color = COLOR_GREEN}
  t:script(909914, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GUARD_COST)
  e1:SetLabel(GUARD_COST_ENA_ALT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:HasGuardIcon() end)
  e1:SetEnaCost("{C}")
  c:RegisterEffect(e1)
end]])
  t:put(909914, 1, "signi_left")
  local g = t:put(t:no("WX25-P2-116"), 1, "ena")  -- サーバント　＃(【ガード】)
  local other = t:put(FILL, 1, "ena")
  t:begin(0, PHASE_ATTACK)
  local r = drive(t, HINT_GUARD, 1, 0)
  t:expect(r ~= nil, "에나의 가드 아이콘 카드로 가드를 묻는다")
  t:expect(t:answer(g))
  t:expect(drive(t, HINT_MAIN, 1, 0), "상대 턴")
  t:expect(t:is_in(g, 1, "trash") and t:is_in(other, 1, "trash"), "두 장 모두 트래시")
  t:expect(t:count(1, "life_cloth") == 5, "가드했다: " .. t:count(1, "life_cloth"))
end)

-- ── EVENT_EFFECT_PLAYED 026 アイヤイ★クイーン ──

case("P2-026: 효과 하나로 ＜遊具＞ 2체가 같이 나와도 한 번만 발동", "WX25-P2-026 FAQ 1", function(t)
  p2(t)
  t:put(N["026"], 0, "lrig_center")
  t:card{cid = 909915, power = 1000, level = 1, color = COLOR_GREEN}
  t:script(909915, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_YUGU),tp,LOCATION_HAND,0,nil):Iter() do Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
end]])
  local h = t:put(909915, 0, "signi_left")
  t:put(N["090"], 0, "hand")  -- 壱ノ遊　カタカタ
  t:put(N["083"], 0, "hand")  -- 壱ノ遊　ビニールサメ
  for _ = 1, 4 do t:put(GREEN, 0, "ena") end
  local a = t:put(OPP8, 1, "signi_left")
  local b = t:put(OPP8, 1, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN, 0), "처리 끝")
  t:expect(t:count(0, "signi_center") + t:count(0, "signi_right") == 2, "2체가 나왔다")
  t:expect(t:count(1, "ena") == 1, "한 번만 에나로: " .. t:count(1, "ena"))
  t:expect(t:is_in(a, 1, "ena") ~= t:is_in(b, 1, "ena"), "한 체만")
end)

-- ── Duel.GetStep() 004 全砲全開 ──

case("P2-004: 시그니 어택 스텝과 루리그 어택 스텝을 구별한다", "WX25-P2-004 FAQ 2", function(t)
  p2(t)
  t:card{cid = 909916, power = 1000, level = 1, color = COLOR_RED}
  t:script(909916, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    if Duel.GetStep()==STEP_SIGNI_ATTACK then Duel.Draw(tp,1) elseif Duel.GetStep()==STEP_LRIG_ATTACK then Duel.Draw(tp,2) end
  end)
  c:RegisterEffect(e1)
end]])
  t:put(909916, 0, "signi_center")
  t:begin(0, PHASE_ATTACK)
  t:expect(drive(t, HINT_MAIN, 1, 0), "상대 턴")
  -- 시그니 어택 1장 + 루리그 어택 2장(상대 턴의 드로 페이즈는 상대 것)
  t:expect(t:count(0, "hand") == 3, "패: " .. t:count(0, "hand"))
end)

-- ── EFFECT_TREAT_RESONA 052 羅星闘姫　ミルキィウェイ ──

case("P2-052: 「レゾナとしても扱う」를 얻으면 내 효과의 「それがレゾナの場合」에 맞는다", "WX25-P2-052 FAQ 1", function(t)
  p2(t)
  local m = t:put(N["052"], 0, "signi_center")
  t:put(N["070"], 0, "signi_left")  -- 羅星　アプス
  t:put(N["064"], 0, "ena")
  t:put(N["064"], 0, "ena")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)), "【起】")
  t:expect(drive(t, HINT_MAIN, 0), "처리 끝")
  t:expect(t:power(m) == 20000, "＋10000: " .. t:power(m))
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_ATTACK_SIGNI, 0), "어택 페이즈 개시 시 처리 뒤")
  t:expect(t:power(m) == 30000, "アプス가 레조나로 보고 ＋10000: " .. t:power(m))
end)

-- ── 플레이어가 얻은 【起】 001 スター・ダスト ──

case("P2-001: 「あなたは以下の能力を得る」의 【起】는 카드 없이 플레이어 행동으로 쓴다", "WX25-P2-001 카드 텍스트, FAQ 1", function(t)
  p2(t)
  local a = t:put(N["001"], 0, "lrig_deck")
  local g = t:put(N["116"], 0, "hand")  -- サーバント　＃(《ガードアイコン》)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:action(ACT_ABILITY, nil, 0) == nil, "쓰기 전에는 없다")
  t:expect(t:answer(t:action(ACT_USE, a)))
  t:expect(drive(t, HINT_MAIN, 0), "아츠 처리 끝")
  local act = t:action(ACT_ABILITY, nil, 0)
  t:expect(act ~= nil, "플레이어의 【起】")
  t:expect(t:answer(act))
  t:expect(drive(t, HINT_MAIN, 0), "【起】 처리 끝")
  t:expect(t:is_in(g, 0, "trash"), "가드 아이콘 시그니를 버렸다")
  t:expect(t:action(ACT_ABILITY, nil, 0) == nil, "《ターン１回》")
end)

-- ── EFFECT_DRAW_LIMIT label PHASE_DRAW TK05 蒼穹将姫　ニヴルヘイム ──

case("P2-TK05: 상대는 드로 페이즈에 합계 1장만 뽑는다", "WX25-P2-TK05 카드 텍스트", function(t)
  p2(t)
  local k = t:put(t:no("WX25-P2-TK05"), 0, "signi_center")
  t:begin(0, PHASE_END)
  t:expect(drive(t, HINT_MAIN, 1), "상대 메인 페이즈")
  t:expect(t:is_in(k, 0, "signi_center"), "장에 있다")
  -- 엔나 페이즈에 패 1장을 에나로 보냈을 수 있으니 합으로 본다(보통은 2장)
  local n = t:count(1, "hand") + t:count(1, "ena")
  t:expect(n == 1, "1장만: " .. n)
end)

-- ── Duel.SelectPile 022 ソウイ＝スリー ワンサイド ──

case("P2-022: 두 묶음은 장수가 보이고 고른 묶음을 버린다", "WX25-P2-022 FAQ 2", function(t)
  p2(t)
  local m = t:put(N["022"], 0, "lrig_center")
  for _ = 1, 3 do t:put(FILL, 1, "hand") end
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)), "ワンサイド")
  local r = drive(t, HINT_PILE, 0)  -- 상대는 첫째 묶음 1장(첫 후보)
  t:expect(r and #r.options == 2 and r.options[1] == 2 and r.options[2] == 5, "1장 묶음·2장 묶음")
  t:expect(t:answer(5))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:count(1, "hand") == 1, "2장 묶음을 버렸다: " .. t:count(1, "hand"))
end)

-- ── EVENT_PHASE_START+PHASE_ENA 005 ブリザード・ウィング · 007 一体分身 ──

case("P2-005·007: 에나 페이즈 개시 시의 드로·에나 차지는 에나에 둘 카드를 고르기 전에. 패 상한 +2", "WX25-P2-005·007 카드 텍스트(사용자 제보 2026-12-17: 효과가 적용되지 않음)", function(t)
  p2(t)
  local draw = t:put(N["005"], 0, "lrig_deck")
  local charge = t:put(N["007"], 0, "lrig_deck")
  t:begin(0, PHASE_MAIN)
  for _, c in ipairs{draw, charge} do
    t:expect(t:wait(HINT_MAIN))
    t:expect(t:answer(t:action(ACT_USE, c)), "아츠 사용")
  end
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:hand_limit(0) == 8 and t:hand_limit(1) == 6, "패 상한 " .. t:hand_limit(0))
  local hand, ena = t:count(0, "hand"), t:count(0, "ena")
  t:expect(drive(t, HINT_ENA_CHARGE, 1), "상대의 에나 페이즈")
  t:expect(t:count(0, "hand") == hand and t:count(0, "ena") == ena, "상대 턴에는 발동하지 않는다")
  t:expect(drive(t, HINT_ENA_CHARGE, 0), "다음 내 에나 페이즈")
  t:expect(t:count(0, "hand") == hand + 3, "드로 2장 + 1장: " .. t:count(0, "hand"))
  t:expect(t:count(0, "ena") == ena + 1, "에나 차지 1: " .. t:count(0, "ena"))
end)

case("ターン開始時: 업 페이즈에서 업한 뒤에 발동한다", "WX20-001 FAQ 1·2", function(t)
  p2(t)
  t:put(t:no("WX20-001"), 1, "lrig_center")
  t:begin(0, PHASE_END)
  local before = t:coins(1)
  t:expect(drive(t, HINT_ENA_CHARGE, 1), "상대 턴")
  t:expect(t:coins(1) == before + 2, "코인 " .. t:coins(1))
end)

case("크래프트 레조나 2택(サシェ·ララ・ルー·ソウイ·アイヤイ·ミュウ): 무엇을 골랐는지 상대·관전자에게 알리지 않는다", "WX25-P2-013·017·021·025 FAQ 1(どちらを加えたかわからないよう)", function(t)
  local from = 300390
  for cid, v in pairs{[3986] = {"サシェ", COLOR_WHITE, 4072}, [3989] = {"ララ・ルー", COLOR_RED, 4074}, [3992] = {"ソウイ", COLOR_BLUE, 4076},
                      [3994] = {"アイヤイ", COLOR_GREEN, 4078}, [3996] = {"ミュウ", COLOR_BLACK, 4080}} do
    for pick = 0, 1 do
      t:start{db = true, seed = 1}
      t:signi(200000, 1000, v[2], 1)
      t:lrig(from, 1, 2, {v[1]}, v[2])
      for p = 0, 1 do
        t:fill(200000, p, "main_deck", 15)
        t:fill(200000, p, "life_cloth", 5)
        t:put(from, p, "lrig_center")
      end
      t:put(200000, 0, "ena")
      local lr = t:put(cid, 0, "lrig_deck")
      t:begin(0, PHASE_GROW)
      t:expect(t:wait(HINT_GROW) and t:answer(lr))
      t:expect(t:wait(HINT_MODE), "둘 중 하나 " .. cid)
      for view = 0, 3 do t:choices(view) end
      t:expect(t:answer(pick))
      t:expect(t:wait(HINT_MAIN))
      local got = t:cards(0, "lrig_deck")
      t:expect(#got == 1 and t:cid(got[1]) == v[3] + pick, "고른 레조나가 루리그 덱에")
      t:expect(t:can_see(0, got[1]) and not t:can_see(1, got[1]), "상대는 카드를 못 본다")
      for view = 0, 3 do
        local n = 0
        for _, c in ipairs(t:choices(view)) do if c.hint == HINT_MODE then n = n + 1 end end
        t:expect(n == ((view == 0 or view == 3) and 1 or 0), ("뷰 %d의 선택 알림 %d"):format(view, n))
      end
    end
  end
end)
