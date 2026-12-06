-- WXDi-P13-058 幻怪　モクモレン//ディソナ
-- 【常】：対戦相手のターンの間、あなたの場に他の《ディソナアイコン》のシグニがあるかぎり、このシグニは【シャドウ（レベル１）】と【シャドウ（レベル２）】を得る。（このシグニは対戦相手のレベル１のルリグとレベル１のシグニによって対象にされない。レベル２についても同様である）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 【シャドウ（レベル１）】【シャドウ（レベル２）】: 레벨 1·2인 루리그·시그니에게 대상이 되지 않는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local h=e:GetHandler()
    local tp=h:GetControler()
    return Duel.GetTurnPlayer()~=tp
      and Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetValue(function(e,x)
    return x~=nil and (x:IsSigni() or x:IsType(TYPE_LRIG)) and (x:GetLevel()==1 or x:GetLevel()==2)
  end)
  c:RegisterEffect(e1)
end
