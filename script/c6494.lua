-- WXK04-038 羅植　ユリ
-- 【自】《ターン１回》：このシグニがアタックしたとき、対戦相手のレベル１以下のシグニ１体を対象とし、このターンにあなたのエナゾーンに＜植物＞のシグニが１枚以上置かれていた場合、あなたのエナゾーンから＜植物＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCountLimit(1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=1 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp,eg)
    local tc=Duel.GetFirstTarget()
    -- 이 시그니가 나오기 전에 놓인 것도(FAQ 1). 그 뒤 에나를 떠났어도 「置かれていた」
    local placed=Duel.GetEnaPlacedThisTurn(tp):Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_SHOKUBUTSU) end,nil)
    if not (tc and tc:IsRelateToEffect(e) and placed:GetCount()>0) then return end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_SHOKUBUTSU) end,tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 and Duel.SelectYesNo(tp) and Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)>0 then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
