-- WX25-P3 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(3자리) → cid
local FILL, ATK = 100, 101

local function p3(t, opp_deck, my_lrig, opp_life)
  t:start{db = true, seed = 1}
  for i = 1, 118 do N[("%03d"):format(i)] = t:no(("WX25-P3-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(ATK, 8000, COLOR_RED, 2)
  t:fill(FILL, 0, "main_deck", 15)
  if opp_deck ~= false then t:fill(FILL, 1, "main_deck", 15) end
  t:fill(FILL, 0, "life_cloth", 5)
  if opp_life ~= false then t:fill(FILL, 1, "life_cloth", 5) end
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  if my_lrig ~= false then t:put(t:no("WXDi-D01-004"), 0, "lrig_center") end
end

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

-- 카드 하나에 지속 효과 하나를 거는 시험 카드
local function field_card(t, cid, code_src)
  t:card{cid = cid, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(cid, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetRange(LOCATION_SZONE)
]] .. code_src .. [[
  c:RegisterEffect(e1)
end]])
end

-- ── EFFECT_CRUSH_SWAP 004 炎転攻勢 ──

case("P3-004: 【ダブルクラッシュ】면 1장만 상대 라이프로 바뀐다", "WX25-P3-004 FAQ 3", function(t)
  p3(t)
  field_card(t, 909921, [[
  e1:SetCode(EFFECT_CRUSH_SWAP)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:GetControler()~=e:GetHandlerPlayer() end)
]])
  t:put(909921, 1, "signi_left")
  t:card{cid = 909922, power = 8000, level = 2, color = COLOR_RED}
  t:script(909922, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_DOUBLE_CRUSH)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
end]])
  t:put(909922, 0, "signi_center")
  t:begin(0, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_SIGNI, 0)
  t:expect(r and t:answer(r.options[1]))
  drive(t, HINT_ATTACK_LRIG, 0)
  t:expect(t:count(1, "life_cloth") == 4, "한 장은 크러시: " .. t:count(1, "life_cloth"))
  t:expect(t:count(0, "life_cloth") == 4, "한 장은 상대 라이프로: " .. t:count(0, "life_cloth"))
end)

-- ── EFFECT_CRUSH_TO_TRASH 032 虚幸の冥者　ハナレ ルミナス ──

case("P3-032: 어택으로 크러시되는 맨 위 카드는 트래시로, 라이프 버스트 없음", "WX25-P3-032 카드 텍스트, FAQ 2", function(t)
  p3(t)
  field_card(t, 909923, [[
  e1:SetCode(EFFECT_CRUSH_TO_TRASH)
  e1:SetTargetRange(0,1)
]])
  t:put(909923, 0, "signi_left")
  local a = t:put(ATK, 0, "signi_center")
  t:begin(0, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_SIGNI, 0)
  t:expect(r and t:answer(a))
  drive(t, HINT_ATTACK_LRIG, 0)
  t:expect(t:count(1, "life_cloth") == 4, "크러시: " .. t:count(1, "life_cloth"))
  t:expect(t:count(1, "trash") == 1 and t:count(1, "ena") == 0, "체크 존 대신 트래시(에나로 가지 않는다)")
end)

-- ── EFFECT_CANNOT_LOSE + SetTarget 049 ワンデイ・ポリス ──

case("P3-049: 루리그로부터의 데미지로는 패배하지 않는다", "WX25-P3-049 카드 텍스트", function(t)
  p3(t, nil, nil, false)
  field_card(t, 909924, [[
  e1:SetCode(EFFECT_CANNOT_LOSE)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:GetControler()~=e:GetHandlerPlayer() and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) end)
]])
  t:put(909924, 1, "signi_left")
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(not t:ended(), "패배하지 않았다")
end)

-- ── EFFECT_NO_REFRESH 028 虚幸の閻魔王姫　ウリス ──

case("P3-028: 리프레시할 수 없으면 덱 0장으로 계속", "WX25-P3-028 FAQ 1", function(t)
  p3(t, false)
  field_card(t, 909925, [[
  e1:SetCode(EFFECT_NO_REFRESH)
  e1:SetTargetRange(0,1)
]])
  t:put(909925, 0, "signi_left")
  t:fill(FILL, 1, "trash", 5)
  t:begin(0, PHASE_END)
  t:expect(drive(t, HINT_MAIN, 1), "상대 메인 페이즈")
  t:expect(t:count(1, "main_deck") == 0 and t:count(1, "trash") == 5, "리프레시하지 않았다")
  t:expect(not t:ended(), "게임은 계속")
end)

-- ── EFFECT_ALL_NAMES 037 紡ぎし者　エナ ──

case("P3-037: 장의 エナ는 모든 루리그의 카드명을 가진다", "WX25-P3-037 FAQ 2", function(t)
  p3(t, nil, false)
  t:put(N["037"], 0, "lrig_center")
  t:card{cid = 909926, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909926, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local l=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if l and l:IsCardName(4092) then Duel.Draw(tp,1) end
    if l and l:IsCardName(4107) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end]])
  local h = t:put(909926, 0, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local before = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:count(0, "hand") == before + 1, "루리그 이름만(아츠는 아니다): " .. t:count(0, "hand") - before)
end)

-- ── EVENT_EFFECT_TO_HAND 023 みこみこ☆さんさんおせおせ 永遠♡不滅☆宣言 ──

case("P3-023: 효과 하나로 여러 장이 패에 와도 한 번만 버리게 한다", "WX25-P3-023 카드 텍스트", function(t)
  p3(t, nil, false)
  local m = t:put(N["023"], 0, "lrig_center")
  t:card{cid = 909927, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909927, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e1)
end]])
  local h = t:put(909927, 1, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)), "永遠♡不滅☆宣言")
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 1), "상대 메인 페이즈")
  local before = t:count(1, "hand")
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN, 1))
  t:expect(t:count(1, "hand") == before + 1, "2장 뽑고 1장 버림: " .. t:count(1, "hand") - before)
end)

-- ── aux.GainShinseitai·ShinseitaiCount·RemoveShinseitai (023·058) ──

case("P3-058: 【みこみこ親衛隊】는 개수를 세고 원하는 만큼 없앤다", "WX25-P3-058 카드 텍스트, WXDi-P12-050 FAQ 2", function(t)
  p3(t)
  t:card{cid = 909928, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909928, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,tp)
    aux.GainShinseitai(e,1-tp)
    aux.GainShinseitai(e,1-tp)
    aux.GainShinseitai(e,1-tp)
    aux.RemoveShinseitai(1-tp,1)
    Duel.Draw(tp,aux.ShinseitaiCount(1-tp))
  end)
  c:RegisterEffect(e1)
end]])
  local h = t:put(909928, 0, "signi_left")
  for _ = 1, 4 do t:put(FILL, 1, "hand") end
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  local before = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:count(0, "hand") == before + 2, "남은 親衛隊 2개: " .. t:count(0, "hand") - before)
  -- 상대 턴 종료 시 남은 2개가 각각 1장씩 버리게 한다
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(drive(t, HINT_MAIN, 0), "다음 내 턴")
  t:expect(t:count(1, "trash") >= 2, "親衛隊마다 버렸다: " .. t:count(1, "trash"))
end)
