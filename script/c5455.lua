-- WXDi-P08-075 凶魔　ワイト
-- 【自】：あなたの効果によってこのカードが捨てられたとき、《無》を支払ってもよい。そうした場合、このカードをトラッシュから手札に加える。
-- ライフバースト：対戦相手のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 코스트로 버린 것은 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local h=e:GetHandler()
    return rp==h:GetOwner() and r&REASON_DISCARD~=0 and r&REASON_EFFECT~=0 and r&REASON_COST==0 and h:IsPreviousLocation(LOCATION_HAND)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") and h:IsLocation(LOCATION_TRASH) then Duel.SendToHand(h) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)==1 and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-12000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
