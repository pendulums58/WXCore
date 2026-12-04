-- WXDi-P06-073 翠天　スクナビコナ
-- 【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。
-- ①あなたのトラッシュから＜天使＞のシグニ１枚を対象とし、それをエナゾーンに置く。
-- ②あなたのエナゾーンから＜天使＞のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 없어도 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_TENSHI),tp,e:GetLabel()==0 and LOCATION_TRASH or LOCATION_ENA,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then Duel.SendToEna(tc) else Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
