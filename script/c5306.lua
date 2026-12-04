-- WXDi-P06-059 電動馬の発掘
-- 以下の２つから１つを選ぶ。
-- ①《ライズアイコン》を持つあなたのシグニの下にある赤のシグニ１枚を対象とし、それを手札に加える。
-- ②《ライズアイコン》を持つあなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋3000し、それは「【自】：このシグニがアタックしたとき、自身のパワー以下の対戦相手のシグニ１体を対象とし、《無》《無》を支払ってもよい。そうした場合、それをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      local g=Group.CreateGroup()
      for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:HasRiseIcon() end,tp,LOCATION_SZONE,0,nil):Iter() do
        g:Merge(x:GetUnderGroup():Filter(function(u) return u:IsSigni() and u:IsColor(COLOR_RED) end,nil))
      end
      if g:GetCount()>0 then Duel.SelectTargetGroup(tp,g,1,1) end
    else
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_SZONE,0,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then Duel.SendToHand(tc) return end
    aux.AddPower(e,tc,3000)  -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local p=e2:GetHandler():GetPower()
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=p end,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    g:SetOperation(function(e2,tp2)
      local x=Duel.GetFirstTarget()
      if not (x and x:IsRelateToEffect(e2)) or not Duel.CanPayEna(tp2,"{C}{C}") or not Duel.SelectYesNo(tp2) then return end
      if Duel.PayEna(tp2,"{C}{C}") and x:IsRelateToEffect(e2) then Duel.Banish(x) end
    end)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
