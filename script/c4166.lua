-- WX25-P3-103 ツヴァイ＝ドクヤ
-- 【出】エナゾーンから＜毒牙＞のシグニ１枚をトラッシュに置く：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.EnaTrashCost(1,aux.ClassFilter(0,RACE_DOKUGA)))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-5000) end end)
  c:RegisterEffect(e1)
end
