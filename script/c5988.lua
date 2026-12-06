-- WXDi-P16-044 牙・ミカエラ
-- 【出】：対戦相手のルリグ１体を対象とし、それを凍結する。
-- 【出】：次の対戦相手のターン終了時まで、このルリグは「【常】：対戦相手のシグニの【自】能力は発動しない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e1)
  -- 【ランサー】·라이프 버스트는 【自】가 아니라 막지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    -- [まで] 다음 상대 턴 종료 시까지 「【常】：対戦相手のシグニの【自】能力は発動しない。」
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_DISABLE_ABILITY)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetTargetRange(0,LOCATION_SZONE+aux.LOCATION_NONFIELD)
    g:SetTarget(function(e2,x) return x:IsSigni() end)
    g:SetValue(ABILITY_AUTO)
    g:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
