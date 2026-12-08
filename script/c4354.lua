-- WX26-P1-095 蒼美　ベラッジオ
-- 【常】《相手ターン》：あなたの手札が４枚以上あるかぎり、このシグニのパワーは＋4000される。
-- 【自】：対戦相手の効果によってこのカードが捨てられたとき、《無》を支払ってもよい。そうした場合、カードを１枚引く。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 相手ターン、手札が４枚以上あるかぎり、パワー＋4000
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return (Duel.GetTurnPlayer()~=e:GetHandlerPlayer()) and Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_HAND,0,nil):GetCount()>=4 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return e:GetHandler():IsPreviousLocation(LOCATION_HAND) and (r&REASON_DISCARD)~=0 and rp==1-tp and (r&REASON_EFFECT)~=0
  end)
  e2:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then Duel.Down(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
