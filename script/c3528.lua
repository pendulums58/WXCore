-- WX24-P3-034 炎官鳥
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②あなたの手札が０枚の場合、対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      local m=aux.BanishPowerLimit(e,8000)
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil)
    elseif Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 then
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    end
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
