-- WXDi-CP01-034 コード２４３４　空星きらめ
-- 【常】：対戦相手のターンの間、あなたの場に他の＜バーチャル＞のシグニがあるかぎり、このシグニのパワーは＋2000され、このシグニは【シャドウ（レベル１）】を得る。（このシグニは対戦相手のレベル１のルリグとレベル１のシグニによって対象にされない）
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- [の間] 【常】
  local con=function(e)
    local h=e:GetHandler()
    return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0
  end
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(con)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(con)
  e2:SetValue(function(e,x) return x and (x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and x:GetLevel()==1 end)
  c:RegisterEffect(e2)
end
