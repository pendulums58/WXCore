-- WXDi-P05-077 照地
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のパワー8000以上のシグニ１体を対象とし、あなたのエナゾーンから＜天使＞のシグニ１枚をトラッシュに置き手札から＜天使＞のシグニを１枚捨てる。そうした場合、それをバニッシュする。
-- ②あなたのエナゾーンから《翠天姫　ガイア》１枚を対象とし、それを手札に加える。
-- ライフバースト：対戦相手のレベル２以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
s.tenshi=aux.ClassFilter(0,RACE_TENSHI)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=8000 end,tp,0,LOCATION_SZONE,1,1,nil)
    else Duel.SelectTarget(tp,function(x) return x:IsCardName(5224) end,tp,LOCATION_ENA,0,1,1,nil) end
  end)
  -- 한쪽만은 하지 않는다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==1 then Duel.SendToHand(tc) return end
    local ena=Duel.GetMatchingGroup(s.tenshi,tp,LOCATION_ENA,0,nil)
    if ena:GetCount()==0 or Duel.GetMatchingGroup(s.tenshi,tp,LOCATION_HAND,0,nil):GetCount()==0 then return end
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_EFFECT)
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,s.tenshi),REASON_EFFECT+REASON_DISCARD)>0 and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=2 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
