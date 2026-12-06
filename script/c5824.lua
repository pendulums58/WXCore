-- WXDi-P14-051 コードアート　LION//フェゾーネ
-- 【出】：ターン終了時まで、対戦相手のレベル２以下のすべてのシグニは能力を失う。（この能力の発動後に場に出たシグニはこの効果の影響を受けない）
local s,id=GetID()
function s.initial_effect(c)
  -- 그때 장에 있는 상대 레벨 2 이하 시그니만(뒤에 나온 것은 아니다). 색·클래스 등은 그대로(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetLevel()<=2 end,tp,0,LOCATION_SZONE,nil):Iter() do
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
end
