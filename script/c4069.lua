-- WX25-P2-110 ダーク・ファング
-- あなたのトラッシュから＜電機＞のシグニ１枚を対象とし、それを場に出す。ターン終了時まで、それは「【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。①対戦相手は手札を２枚捨てる。②対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。」を得る。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.PutOnField(tc,tp) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetDeclare(function(e2,tp2) e2:SetLabel(Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1))) end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      if e2:GetLabel()==1 then Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil) end
    end)
    g:SetOperation(function(e2,tp2)
      if e2:GetLabel()==0 then aux.Discard(1-tp2,2) return end
      local t=Duel.GetFirstTarget()
      if t and t:IsRelateToEffect(e2) then aux.AddPower(e2,t,-5000) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) then return end
    if Duel.CanPutAll(Group.CreateGroup(x),tp) and Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then Duel.PutOnField(x,tp) else Duel.SendToHand(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
