-- WXDi-P02-084 凶天　エレボス
-- 【出】：ターン終了時まで、対戦相手のすべてのシグニのパワーを－1000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [まで] 처리할 때 장에 있는 시그니만(FAQ 1)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do aux.AddPower(e,x,-1000) end
  end)
  c:RegisterEffect(e1)
end
