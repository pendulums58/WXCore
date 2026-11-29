-- WXEX2-36 太陽の射手　カルルナ
-- 【常】：対戦相手のターンの間、《ライズアイコン》を持つあなたのシグニは《ライズアイコン》を持たない対戦相手のシグニの効果を受けない。
-- 【出】《赤》：このシグニをチアガールにする。
-- 【起】《ダウン》：あなたのトラッシュからレベル３以下の＜武勇＞のシグニ１枚を対象とし、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_IMMUNE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:HasRiseIcon() end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,sc,sp) return sp~=e:GetHandlerPlayer() and sc and sc:IsSigni() and not sc:HasRiseIcon() end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{R}")
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(aux.SelfDownCost)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return aux.ClassFilter(0,RACE_BUYU)(x) and x:GetLevel()<=3 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e3)
end
