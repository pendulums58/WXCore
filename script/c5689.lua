-- WXDi-P12-082 羽化
-- 以下の２つから１つを選ぶ。
-- ①あなたの場に《ディソナアイコン》のシグニがある場合、【エナチャージ１】をする。
-- ②あなたのエナゾーンから《ディソナアイコン》のシグニ１枚を対象とし、それを手札に加える。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.dis(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    e:SetLabel(Duel.SelectModes(tp,1,1,aux.Stringid(id,0),aux.Stringid(id,1))[1])
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      if Duel.GetMatchingGroup(s.dis,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then Duel.EnaCharge(tp,1) end
      return
    end
    local tc=Duel.SelectTarget(tp,s.dis,tp,LOCATION_ENA,0,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.SelectOption(tp,x,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
end
