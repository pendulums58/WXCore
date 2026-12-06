-- WX24-P1-055 中装　ライジョー
-- 【常】：あなたの場に他の＜アーム＞のシグニがあるかぎり、このシグニは【シュート】を得る。
-- ライフバースト：対戦相手のルリグ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHOOT)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e)
    local h=e:GetHandler()
    return Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_ARM) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
  end)
  c:RegisterEffect(e2)
end
