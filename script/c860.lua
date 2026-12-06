-- WX24-P3-040 パープル・ストーム
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- ②表記されているパワーと異なるパワーの対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- （表記されているパワーとは、元々それに印刷されている値である）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  -- 수정·기본 파워 변경 모두(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local f=e:GetLabel()==0 and Card.IsSigni or function(x) return x:IsSigni() and x:GetPower()~=x:GetOriginalPower() end
    Duel.SelectTarget(tp,f,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then aux.AddPower(e,tc,-8000)
    elseif tc:GetPower()~=tc:GetOriginalPower() then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
