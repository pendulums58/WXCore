-- WXDi-P13-061 リズミック・フォーチュン
-- あなたの《ディソナアイコン》のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋3000し、それは「【自】：対戦相手のターン終了時、カードを１枚引くか【エナチャージ１】をする。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    aux.AddPower(e,tc,3000):SetReset(RESET_PHASE+PHASE_END,n)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_TURN_END)
    g:SetRange(LOCATION_SZONE)
    g:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()~=tp2 end)
    g:SetOperation(function(e2,tp2)
      if Duel.SelectOption(tp2,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp2,1) else Duel.EnaCharge(tp2,1) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,n)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
