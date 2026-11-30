-- WXDi-P01-077 大蛇
-- 対戦相手のパワー15000以上のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  for _,v in ipairs({{EFFECT_TYPE_ACTIVATE,15000},{EFFECT_TYPE_LIFEBURST,7000}}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(v[1])
    if v[1]==EFFECT_TYPE_ACTIVATE then e1:SetDescription(aux.Ability(id,0)) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=v[2] end,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(aux.BanishOp)
    c:RegisterEffect(e1)
  end
end
