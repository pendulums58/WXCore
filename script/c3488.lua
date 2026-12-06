-- WX24-P2-080 BUNNY CHARGE
-- カードを２枚引く。手札を１枚捨ててもよい。そうした場合、このターンの次のアタックフェイズ終了時、あなたの手札からレベル２以下の＜遊具＞のシグニ１枚を場に出してもよい。そのシグニの【出】能力は発動しない。
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)
    -- 이 턴의 다음 어택 페이즈 종료 시 한 번
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_PHASE_END+PHASE_ATTACK)
    e1:SetCondition(function() return not done end)
    e1:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:IsLevelBetween(0,2) end,tp2,LOCATION_HAND,0,nil)
      if g:GetCount()==0 or not Duel.SelectYesNo(tp2) then return end
      Duel.PutOnField(Duel.SelectCards(tp2,g,1,1):GetFirst(),tp2,true)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  e2:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e2)
end
