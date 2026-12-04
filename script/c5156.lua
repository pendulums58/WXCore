-- WXDi-P04-045 コードアート　Rングライト
-- 【自】：このシグニがバニッシュされたとき、あなたの手札からスペル２枚を公開してもよい。そうした場合、カードを１枚引く。
-- 【自】：あなたのメインフェイズ開始時、あなたのデッキの一番上を公開する。それがスペルの場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetOperation(function(e,tp)
    if aux.RevealFromHand(tp,function(x) return x:IsType(TYPE_SPELL) end,2):GetCount()==2 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 스펠이면 그 카드를 뽑는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsType(TYPE_SPELL) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
end
