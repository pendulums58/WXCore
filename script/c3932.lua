-- WX25-P1-075 爆左砲　コック
-- 《クロスアイコン》《轟中砲　ヘッケラ》か《小右砲 エペナナ》の左（この条件を満たしているなら、それらはクロス状態である）
-- 【クロス自】《ターン１回》：このシグニが《ヘブン》したとき、対戦相手のパワー10000以下のシグニ１体を対象とし、あなたのエナゾーンから＜ウェポン＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。（クロス状態のシグニがアタックしたとき、アタックしたシグニとクロスしているシグニがダウン状態なら、それらは《ヘブン》する）
local s,id=GetID()
function s.initial_effect(c)
  aux.AddCross(c,3912,CROSS_LEFT)
  aux.AddCross(c,3930,CROSS_LEFT)
  local h1=Effect.CreateEffect(c)
  h1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  h1:SetDescription(aux.Ability(id,1))
  h1:SetCode(EVENT_HEAVEN)
  h1:SetRange(LOCATION_SIGNI)
  h1:SetCountLimit(1)
  h1:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) end)
  h1:SetTarget(aux.BanishPowerTarget(10000))
  h1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_WEAPON),tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 and Duel.SelectYesNo(tp) and Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(h1)
end
