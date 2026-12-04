-- WXDi-P07-072 蒼天　カイニス
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のパワー3000以下のシグニ１体を対象とし、それをデッキの一番下に置く。②対戦相手のパワー8000以下のシグニ１体を対象とし、《コインアイコン》を支払ってもよい。そうした場合、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=e:GetLabel()==0 and 3000 or 8000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=n end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==1 and not (Duel.GetCoin(tp)>=1 and Duel.SelectYesNo(tp) and Duel.PayCoin(tp,1)) then return end
    Duel.SendToDeckBottom(Group.CreateGroup(tc),false)
  end)
  c:RegisterEffect(e1)
end
