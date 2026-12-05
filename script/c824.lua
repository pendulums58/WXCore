-- WXDi-P12-073 蒼将　ソウイ//ディソナ
-- 【常】：対戦相手の凍結状態のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- 【出】：対戦相手の手札が１枚以下の場合、対戦相手のシグニ１体を対象とし、それを凍結し、ターン終了時まで、このシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 배틀 상대(어택하면 정면, 어택받으면 어택한 시그니)가 동결 상태일 때
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_KILL_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local h,a=e:GetHandler(),Duel.GetAttacker()
    if not a then return false end
    local o=a==h and h:GetFrontCard() or a
    return o~=nil and o:IsFrozen()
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
