-- WXDi-P12-056 聖天　タウィル//ディソナ
-- 【自】：このシグニがアタックしたとき、あなたのエナゾーンとトラッシュに《ディソナアイコン》のカードが合計７枚以上ある場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA+LOCATION_TRASH,0,nil):GetCount()>=7 end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
