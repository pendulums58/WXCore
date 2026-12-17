-- WX18-070 羅星　≡スペースパ≡
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。それがレベル４のシグニの場合、それをあなたのエナゾーンに置くか手札に加える。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:GetCount()==0 then return end
    local hits=g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==4 end,nil)
    local hit=hits:GetCount()>0
    for x in hits:Iter() do if Duel.SelectOption(tp,x,aux.STR.TO_ENA,aux.STR.TO_HAND)==0 then Duel.SendToEna(x) else Duel.SendToHand(x) end end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
