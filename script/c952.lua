-- SPDi43-29 羅輝石 Ｒピア
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《338　レイ》がいる場合、対戦相手のレベル２以下のシグニ１体を対象とし、それのレベル１につき手札から青のカードを１枚捨ててもよい。そうした場合、それをデッキの一番下に置く。
-- 【出】：対戦相手のシグニ１体を対象とし、それを凍結する。
local s,id=GetID()
local REI=947  -- 《338　レイ》 = 《黎明へ飛翔 レイ》(같은 팩, 《335　アキノ》와 같은 표기. SPDi43-28 FAQ 1)
local function blue(x) return x:IsColor(COLOR_BLUE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(REI) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local n=tc:GetLevel()
    if Duel.GetMatchingGroup(blue,tp,LOCATION_HAND,0,nil):GetCount()<n or not Duel.SelectYesNo(tp) then return end
    if n==0 or Duel.SendToTrash(Duel.SelectDiscard(tp,n,n,blue),REASON_EFFECT+REASON_DISCARD)==n then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e2)
end
