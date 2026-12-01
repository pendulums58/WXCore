-- WXDi-P02-078 コードメイズ　フジサパ
-- 【起】《緑》《無》《無》：対戦相手のパワー10000以上のシグニ１体を対象とし、それとこのシグニをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 각자의 덱 아래(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("{G}{C}{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    local g=Group.CreateGroup()
    if tc and tc:IsRelateToEffect(e) then g:AddCard(tc) end
    if h:IsLocation(LOCATION_SZONE) then g:AddCard(h) end
    if g:GetCount()>0 then Duel.SendToDeckBottom(g,false) end
  end)
  c:RegisterEffect(e1)
end
