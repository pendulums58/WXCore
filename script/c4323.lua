-- WX26-P1-060 幻蟲姫　オタガメ
-- 【自】：このシグニがアタックしたとき、カードを１枚引く。
-- 【自】：あなたのメインフェイズの間、このカードが捨てられたとき、このカードをトラッシュから場に出してもよい。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return e:GetHandler():IsPreviousLocation(LOCATION_HAND) and (r&REASON_DISCARD)~=0
      and Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN and e:GetHandler():IsLocation(LOCATION_TRASH)
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,0,2,nil)
    end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local g=Duel.GetTargets()
      if g then for tc in g:Iter() do if tc:IsLocation(LOCATION_SZONE) then Duel.Down(tc,REASON_EFFECT) end end end
    else Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(lb)
end
