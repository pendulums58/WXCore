-- WXDi-P09-062 神流の炎舞
-- 以下の２つから１つを選ぶ。
-- ①あなたのトラッシュから＜武勇＞のシグニ１枚を対象とし、《赤》を支払ってもよい。そうした場合、それを手札に加える。
-- ②対戦相手のパワー10000以下のシグニ１体を対象とし、手札から＜武勇＞のシグニを１枚捨てる。そうした場合、それをバニッシュする。
local s,id=GetID()
s.buyu=aux.ClassFilter(0,RACE_BUYU)  -- ＜武勇＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  -- 대상을 먼저 고르고 《赤》을 낸다(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      Duel.SelectTarget(tp,s.buyu,tp,LOCATION_TRASH,0,1,1,nil)
    else
      local n=aux.BanishPowerLimit(e,10000)
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=n end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if e:GetLabel()==0 then
      if not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}") then return end
      if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    else
      local h=Duel.GetMatchingGroup(s.buyu,tp,LOCATION_HAND,0,nil)
      if h:GetCount()==0 or Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD)==0 then return end
      if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
    end
  end)
  c:RegisterEffect(e1)
end
