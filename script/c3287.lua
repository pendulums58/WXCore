-- WXDi-P07-062 羅寂石　ルリル
-- 【出】：あなたの場に他の＜宝石＞のシグニがない場合、あなたは手札を１枚捨てる。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 패가 없으면 아무 일도 없고 장에 남는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local f=aux.ClassFilter(0,RACE_HOUSEKI)
    if Duel.GetMatchingGroup(function(x) return x~=h and f(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 then aux.Discard(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
