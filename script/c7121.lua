-- WXK11-050 理英の白箱　シュレデ
-- 【自】：このシグニがアタックしたとき、《白》を支払ってもよい。そうした場合、あなたの手札からレベル２以下の白のシグニ１枚を場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 낸 시그니의 【出】은 어택 처리 전에 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if not (Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}")) then return end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) and x:GetLevel()<=2 end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()>0 then Duel.PutOnField(Duel.SelectCards(tp,g,1,1):GetFirst(),tp) end
  end)
  c:RegisterEffect(e1)
end
