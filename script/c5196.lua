-- WXDi-P05-003 M.G.D. (ピース)
-- （ピースはあなたの場にルリグが３体いると使用できる）
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のルリグ１体を対象とし、「あなたのエナゾーンからカード１枚をトラッシュに置く。」か「手札を１枚捨てる。」を合計３回行う。そうした場合、このターン、それがアタックしたとき、そのアタックを無効にする。
-- ②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil) end
  end)
  -- 어느 쪽도 할 수 없으면 거기서 끝(FAQ 1)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    local tc=Duel.GetFirstTarget()
    for _=1,3 do
      local ena=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
      local hand=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
      if ena:GetCount()==0 and hand:GetCount()==0 then return end
      local m=ena:GetCount()==0 and 1 or hand:GetCount()==0 and 0 or Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3))
      if m==0 then Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_EFFECT)
      elseif aux.Discard(tp,1)==0 then return end
    end
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local fid=tc:GetFieldID()
    -- [の間] 「このターン」 그것이 어택할 때마다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x==tc and x:GetFieldID()==fid end)
    e1:SetOperation(function() Duel.NegateAttack() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
