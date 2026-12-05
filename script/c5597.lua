-- WXDi-P11-039 聖英姫　ソクラテス
-- 【自】：あなたのアタックフェイズ開始時、あなたの手札を公開してもよい。その後、この方法で公開したシグニのレベルの合計が１０の場合、対戦相手のシグニ１体を対象とし、手札から白のシグニを１枚捨てる。そうした場合、それを手札に戻す。
-- 【起】《ターン１回》《無》《無》：あなたのデッキの上からカードを３枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 공개하면 패 전부(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local hand=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hand:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.RevealCards(hand)
    local n=0
    for x in hand:Iter() do if x:IsSigni() then n=n+x:GetLevel() end end
    if n~=10 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    local w=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_HAND,0,nil)
    if w:GetCount()==0 then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,w,1,1),REASON_EFFECT+REASON_DISCARD)>0 and tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{C}{C}")
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,3,nil,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
