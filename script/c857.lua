-- SPDi37-14 再四再五
-- 対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。あなたのエナゾーンからカードを３枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 상대 시그니가 없어도 쓸 수 있고 뒷부분만(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
    Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local ena=Group.CreateGroup()
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:IsLocation(LOCATION_SIGNI) and x:GetControler()~=tp then Duel.Banish(x) elseif x:IsLocation(LOCATION_ENA) then ena:AddCard(x) end
      end
    end
    if ena:GetCount()>0 then Duel.SendToHand(ena) end
  end)
  c:RegisterEffect(e1)
end
