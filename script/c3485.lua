-- WX24-P2-076 蒼天　アケローン
-- 【常】《相手ターン》：あなたの手札が４枚以上あるかぎり、あなたのシグニのパワーを＋2000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetCondition(function(e)
    local tp=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=4
  end)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
end
