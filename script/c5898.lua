-- WXDi-P15-034 リメンバ・アストロジー
-- 【出】：以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ②対戦相手のシグニ１体を対象とし、《白》《無》を支払ってもよい。そうした場合、それを手札に戻す。
local s,id=GetID()

-- 「ターン終了時まで、それは「【常】：アタックできない。」を得る」
function s.noatk(e,tc)
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Stringid(id,2))
  e1:SetCode(EFFECT_CANNOT_ATTACK)
  e1:SetReset(RESET_PHASE+PHASE_END)
  tc:GrantEffect(e1)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if not tc then return end
    if e:GetLabel()==0 then s.noatk(e,tc) return end  -- [まで] ターン終了時まで
    if Duel.CanPayEna(tp,"{W}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}{C}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
