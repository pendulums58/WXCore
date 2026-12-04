-- WXDi-P05-066 幻水　アナハゼ
-- 【自】：あなたのアタックフェイズ開始時、あなたの手札が７枚以上ある場合、対戦相手のレベル２以下のシグニ１体を対象とし、手札から青のカードを２枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 7장 이상인지는 발동할 때 본다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=7 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local blue=function(x) return x:IsColor(COLOR_BLUE) end
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(blue,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,2,2,blue),REASON_EFFECT+REASON_DISCARD)==2 and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
