-- WX24-P2-048 聖魔姫　イヴ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《満月の使徒　小湊るう子》がいる場合、以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、それのレベル１につき手札から白のカードを１枚捨ててもよい。そうした場合、それを手札に戻す。
-- ②手札をすべて捨ててもよい。この方法でカードを６枚以上捨てた場合、対戦相手のライフクロス１枚を手札に加えさせる。
-- 【起】《ダウン》：あなたの場に＜天使＞のシグニがある場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3436) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if not tc then return end
      local n=tc:GetLevel()
      local white=function(x) return x:IsColor(COLOR_WHITE) end
      if Duel.GetMatchingGroup(white,tp,LOCATION_HAND,0,nil):GetCount()<n or not Duel.SelectYesNo(tp) then return end
      Duel.SendToTrash(Duel.SelectDiscard(tp,n,n,white),REASON_EFFECT+REASON_DISCARD)
      Duel.SendToHand(tc)
      return
    end
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local n=h:GetCount()
    Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD)
    -- 넣는 카드는 상대만 본다(FAQ 1)
    if n>=6 then
      local l=Duel.GetLifetopGroup(1-tp,1)
      if l:GetCount()>0 then Duel.SendToHand(l) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_SIGNI,0,nil):GetCount()>0 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
end
