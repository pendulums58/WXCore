-- WXDi-P06-058 幻焼獣　ベイア
-- 【自】：あなたのアタックフェイズ開始時、このシグニのパワーが8000以上の場合、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 무색은 어느 색과도 공통하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetHandler():GetPower()>=8000 then Duel.SelectTarget(tp,s.NoCenterColor(1-tp),tp,0,LOCATION_ENA,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
-- 「p의 センタールリグと共通する色を持たない」 카드(무색은 어느 색과도 공통하지 않는다)
function s.NoCenterColor(p)
  return function(x)
    local lc=Duel.GetMatchingGroup(nil,p,LOCATION_LRIG,0,nil):GetFirst()
    return x:GetColor()&(lc and lc:GetColor() or 0)==0
  end
end
