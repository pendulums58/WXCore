-- WXDi-P07-073 羅原　In
-- 【自】：対戦相手のアタックフェイズ開始時、ターン終了時まで、あなたのセンタールリグは「【自】：対戦相手のターン終了時、あなたのすべてのシグニをバニッシュする。」を得る。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니가 떠나도 루리그는 얻은 채(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e1:SetOperation(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not lc then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_TURN_END)
    g:SetRange(LOCATION_LRIG)
    g:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()~=tp2 end)
    g:SetOperation(function(e2,tp2)
      local sg=Duel.GetMatchingGroup(Card.IsSigni,tp2,LOCATION_SZONE,0,nil)
      if sg:GetCount()>0 then Duel.Banish(sg) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    lc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
