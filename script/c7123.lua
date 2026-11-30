-- WXK11-052 アーク・オーダー
-- あなたの白のセンタールリグ１体を対象とし、ターン終了時まで、それは「【自】：このルリグがアタックしたとき、あなたのシグニ２体を場からトラッシュに置いてもよい。そうした場合、このルリグをアップする。」を得る。
-- ライフバースト：対戦相手のセンタールリグ１体とシグニ１体を対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_LRIG,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- 시그니가 1체뿐이면 놓을 수 없고 업도 없다(FAQ 1)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local sg=Duel.GetMatchingGroup(Card.IsSigni,tp2,LOCATION_SZONE,0,nil)
      if sg:GetCount()<2 or not Duel.SelectYesNo(tp2) then return end
      if Duel.SendToTrash(Duel.SelectCards(tp2,sg,2,2),REASON_EFFECT)==2 then Duel.Up(e2:GetHandler()) end
    end)
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_GRANT)
    e1:SetLabelObject(g)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.Down(tc) end
    end
  end)
  c:RegisterEffect(e2)
end
