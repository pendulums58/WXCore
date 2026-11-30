-- WXK11-029 美英の鑑賞　ルーブル
-- 【常】：このシグニの正面のシグニの【出】能力は発動しない。
-- 【起】《メインフェイズアイコン》《アタックフェイズアイコン》《無》：このシグニの正面のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 트리거는 하고 발동할 때 막는다. 그 전에 이 시그니가 떠나면 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_DISABLE_ABILITY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetFrontCard() end)
  e1:SetValue(ABILITY_ON_PLAY)
  c:RegisterEffect(e1)
  -- [まで] 지금 정면에 있는 시그니. 나중에 나온 것이나 옮겨 간 뒤에는 상관없다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local f=e:GetHandler():GetFrontCard()
    if chk==0 then return true end
    if f then Duel.SelectTargetGroup(tp,Group.CreateGroup(f),1,1) end
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
