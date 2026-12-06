-- WXDi-P12-073 蒼将　ソウイ//ディソナ
-- 【常】：対戦相手の凍結状態のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- 【出】：対戦相手の手札が１枚以下の場合、対戦相手のシグニ１体を対象とし、それを凍結し、ターン終了時まで、このシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대의 동결 시그니가 이 시그니와의 배틀로 바니시될 때
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsFrozen() end)
  e1:SetValue(function(e,x,from,to,r)
    if r&REASON_BATTLE~=0 then return aux.REDIRECT.KILL_TO_TRASH(e,x,from,to,r) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()<=1 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,4000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
