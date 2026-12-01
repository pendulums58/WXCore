-- WXDi-P02-054 幻水　ホワイトベタ
-- 【常】：対戦相手のターンの間、あなたの手札が４枚以上あるかぎり、このシグニのパワーは＋2000され、このシグニは【シャドウ（シグニ）】を得る。（このシグニは対戦相手のシグニによって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  local con=function(e)
    local p=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=p and Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=4
  end
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(con)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 시그니의 라이프 버스트도 막는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(con)
  e2:SetValue(function(e,x) return x:IsSigni() end)
  c:RegisterEffect(e2)
end
