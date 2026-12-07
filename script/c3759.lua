-- WX25-CP1-050 栗村アイリ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜ブルアカ＞のシグニがある場合、次の対戦相手のターンの間、対戦相手は《無》を支払わないかぎり、中央のシグニゾーンにあるシグニでアタックできない。
-- 【絆常】《相手ターン》：【シャドウ（レベル２以下）】
-- （《相手ターン》の能力は、対戦相手のターンの間にのみ有効になる）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に他の＜ブルアカ＞のシグニがある場合」
local function other_ba(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(other_ba)
  e1:SetOperation(function(e,tp)
    -- [の間] 次の対戦相手のターンの間. 그 턴에 언제 중앙에 나왔든(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_ATTACK_COST)
    e1:SetTargetRange(0,LOCATION_SIGNI)
    e1:SetTarget(function(e2,x) return x:IsInZone("signi_center") end)
    e1:SetCondition(function() return Duel.GetTurnPlayer()~=tp end)
    e1:SetEnaCost("{C}")
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】《相手ターン》: 레벨 2 이하의 루리그·시그니, 레벨 2 이하 시그니 카드의 라이프 버스트(WX25-CP1-050 FAQ 2)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_SHADOW)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  eb:SetValue(function(e,x) return x~=nil and x:GetLevel()<=2 end)
  c:RegisterEffect(eb)
end
