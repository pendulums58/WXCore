-- WXDi-P13-033 イオナ・シャウティ
-- 【出】：ターン終了時まで、対戦相手のすべてのシグニのパワーを－3000する。（この能力の使用後に場に出たシグニはこの効果の影響を受けない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで. 지금 장에 있는 시그니만
    for tc in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do aux.AddPower(e,tc,-3000) end
  end)
  c:RegisterEffect(e1)
end
