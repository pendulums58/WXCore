-- PR-Di038 コードアート　コンボイ
-- 【自】：あなたのアタックフェイズ開始時、このシグニが覚醒状態の場合、次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋2000する。
-- 【起】手札を１枚捨てる：このシグニは覚醒する。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():IsAwakened() end)
  e1:SetOperation(function(e,tp)
    -- [まで] 처리할 때 장에 있는 시그니. 내 턴이라 다음 상대 턴 끝 = 엔드 2번
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      local p=Effect.CreateEffect(e:GetHandler())
      p:SetType(EFFECT_TYPE_SINGLE)
      p:SetCode(EFFECT_UPDATE_POWER)
      p:SetValue(2000)
      p:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(p)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_COST+REASON_DISCARD)
  end)
  e2:SetOperation(function(e) local h=e:GetHandler() if h:IsLocation(LOCATION_SIGNI) then Duel.Awaken(h) end end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e3)
end
