-- WX17-048 コードイート　バゲット
-- 【常】：対戦相手のターンの間、あなたの＜調理＞のシグニ１体がバニッシュされる場合、代わりにそのシグニに付いている【アクセ】１枚をトラッシュに置いてもよい。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 対戦相手のターンの間、＜調理＞のシグニがバニッシュされる場合、代わりにそれに付いている【アクセ】１枚をトラッシュに置いてもよい
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_BANISH_REPLACE)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(LOCATION_SZONE,0)
  e0:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_CHOURI) end)
  e0:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e0:SetValue(function(e,x) return x:GetAcceGroup():GetCount()>0 end)
  e0:SetOperation(function(e,tp,eg) Duel.SendToTrash(Duel.SelectCards(tp,eg:GetFirst():GetAcceGroup(),1,1),REASON_EFFECT) end)
  c:RegisterEffect(e0)
end
