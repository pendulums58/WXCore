-- WX25-P2-049 ドーナ『かっ飛ばす！』
-- 【出】：ターン終了時まで、このルリグは「【自】《ターン１回》：あなたのシグニ１体が場を離れたとき、対戦相手のシグニ１体を対象とし、それを手札に戻す。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_ASSIST) then return end
    -- [まで] ターン終了時まで このルリグが得る【自】
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_LEAVE_FIELD)
    g:SetRange(LOCATION_ASSIST)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg) return eg:Filter(function(x) return x:GetPreviousControler()==tp2 and x:IsType(TYPE_SIGNI) end,nil):GetCount()>0 end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then Duel.SendToHand(tc,REASON_EFFECT) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
