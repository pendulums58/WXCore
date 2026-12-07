-- WX25-P1-077 コードアンチ　ナマリスプ
-- 【自】：あなたのメインフェイズの間、このカードがあなたの＜古代兵器＞のシグニの効果によってデッキからトラッシュに置かれたとき、対戦相手のパワー3000以下のシグニ１体を対象とし、あなたのエナゾーンから＜古代兵器＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
-- ライフバースト：対戦相手のパワー12000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local m1=Effect.CreateEffect(c)
  m1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  m1:SetDescription(aux.Ability(id,0))
  m1:SetCode(EVENT_TO_TRASH)
  m1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if not (r&REASON_EFFECT~=0 and rp==tp and e:GetHandler():IsPreviousLocation(LOCATION_MDECK) and Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN and re) then return false end
    local src=re:GetHandler()
    return src and src:IsSigni() and src:IsClass(0,RACE_KODAIHEIKI)
  end)
  m1:SetTarget(aux.BanishPowerTarget(3000))
  m1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KODAIHEIKI),tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 and Duel.SelectYesNo(tp) and Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(m1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(aux.BanishPowerTarget(12000))
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(lb)
end
