-- WXDi-P11-054 聖将　アストルフォ
-- 【常】：あなたの場にあるすべてのシグニが白であるかぎり、このシグニのパワーは＋4000される。
-- 【常】：あなたのトラッシュに白のカードが１５枚以上あるかぎり、このシグニは「【常】：対戦相手のターンの間、【シャドウ（このシグニのパワー以下のシグニ）】を得る。」を得る。（このシグニは自身のパワー以下の対戦相手のシグニによって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsColor(COLOR_WHITE) end,e:GetHandlerPlayer(),LOCATION_SZONE,0,nil):GetCount()==0
  end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  -- [の間] 얻는 【常】. 시그니의 라이프 버스트도 막는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e)
    local tp=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=tp and Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_TRASH,0,nil):GetCount()>=15
  end)
  e2:SetValue(function(e,sc) return sc~=nil and sc:IsSigni() and sc:GetPower()<=e:GetHandler():GetPower() end)
  c:RegisterEffect(e2)
end
