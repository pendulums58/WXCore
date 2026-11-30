-- WXDi-P01-071 翠魔　ヴァサゴ
-- 【自】：このシグニがコストか効果によって場からトラッシュに置かれたとき、【エナチャージ１】をする。
-- 【出】：あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋3000する。あなたのデッキの一番上のカードをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 리미트 초과·リムーブ·배틀·파워 0 이하는 아니다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return e:GetHandler():IsPreviousLocation(LOCATION_SZONE) and (r&(REASON_EFFECT|REASON_COST))~=0 and (r&REASON_BANISH)==0
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,3000) end  -- [まで] ターン終了時まで
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,1),REASON_EFFECT)
  end)
  c:RegisterEffect(e2)
end
