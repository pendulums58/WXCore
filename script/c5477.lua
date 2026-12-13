-- WXDi-P09-034 あーやの畳返し！
-- 【出】：対戦相手のシグニ１体を対象とし、それを裏向きにする。このターン終了時、この方法で裏向きにしたシグニを、同じ場所にシグニがない場合、表向きにする。同じ場所にシグニがある場合、トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다). 붙은 카드는 룰 처리로 치운다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if not Duel.SetLayer(tc,LAYER_FACEDOWN,1-tp,tc:GetZone()) then return end
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      if not tc:IsLocation(LOCATION_FACEDOWN) then return end
      if not Duel.OpenLayer(tc) then Duel.SendToTrash(tc,REASON_EFFECT) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
