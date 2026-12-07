-- WX25-P1-097 楽団
-- 以下の２つから１つを選ぶ。
-- ①あなたのエナゾーンから緑のシグニ１枚を対象とし、それを場に出す。
-- ②あなたのエナゾーンから共通するクラスを持たない緑のシグニ２枚を対象とし、それらを場に出す。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local green=function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,green,tp,LOCATION_ENA,0,1,1,nil) return end
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==2 and aux.NoCommonClass(sg) end)
    Duel.SelectTarget(tp,green,tp,LOCATION_ENA,0,2,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(lb)
end
