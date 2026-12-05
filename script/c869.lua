-- WXDi-P10-046 聖天　アルテミス
-- 【常】《相手ターン》：このシグニは対戦相手のレベル２以下の、ルリグとシグニの効果によってバニッシュされない。（シグニとのバトルやパワーが０以下になった場合はバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_BANISH_IMMUNE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,sc,sp)
    return sp~=e:GetHandlerPlayer() and sc~=nil and (sc:IsSigni() or sc:IsType(TYPE_LRIG) or sc:IsType(TYPE_ASSIST_LRIG)) and sc:GetLevel()<=2
  end)
  c:RegisterEffect(e1)
end
