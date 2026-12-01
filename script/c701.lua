-- WXDi-P02-074 幻水　キュウセン
-- 【自】：このシグニがアタックしたとき、このターンにあなたのデッキからカードが１枚以上エナゾーンに移動していた場合、対戦相手のパワー8000以下のシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 【エナチャージ】도 덱에서 에나로 옮긴 것(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return s.fromdeck(tp) end)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{G}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{G}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
-- 이 턴에 내 에나에 놓인 카드 중 덱에서 온 것이 있는가. 근사: 그 뒤 에나에서 다시 옮겨진 카드는 어디서 왔는지 모른다(WXDi-P01-042와 같다)
function s.fromdeck(tp)
  return Duel.GetEnaPlacedThisTurn(tp):Filter(function(x) return x:IsPreviousLocation(LOCATION_MDECK) end,nil):GetCount()>0
end
