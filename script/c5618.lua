-- WXDi-P11-069 羅植　ルリマツリ
-- 【常】：あなたの手札が４枚以上あるかぎり、このシグニのパワーは＋3000される。
-- 【自】：対戦相手のターン終了時、カードを１枚引く。
-- 【自】：あなたがこのカードを捨てたとき、手札を１枚捨ててもよい。そうした場合、【エナチャージ１】をする。
-- ライフバースト：カードを３枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_HAND,0,nil):GetCount()>=4 end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  -- 내 패에서 버려졌을 때(코스트·효과·룰 모두. 「対戦相手は手札を捨てる」로 버리는 것도 버리는 사람은 나)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_TO_TRASH)
  e3:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return r&REASON_DISCARD~=0 and e:GetHandler():IsPreviousLocation(LOCATION_HAND)
  end)
  e3:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)>0 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetOperation(function(e,tp) Duel.Draw(tp,3) end)
  c:RegisterEffect(e4)
end
