-- WXDi-P03-070 蒼将　リクソン
-- 【出】：対戦相手の手札が５枚以上ある場合、対戦相手は手札を１枚捨てる。
-- 【起】《青》《青》《無》：対戦相手の手札が０枚の場合、ターン終了時まで、このシグニは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=5 end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
  -- 패 장수는 사용할 때만 본다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetEnaCost("{U}{U}{C}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) and Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()==0 then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
