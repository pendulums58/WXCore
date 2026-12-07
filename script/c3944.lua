-- WX25-P1-087 LET　FLY
-- あなたの＜原子＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【自】：このシグニがバニッシュされたとき、以下の２つから１つを選ぶ。①対戦相手の手札を１枚見ないで選び、捨てさせる。②対戦相手のシグニ１体を対象とし、《青》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－8000する。」を得る。
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_GENSHI),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで 얻은 【自】
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_BANISHED)
    g:SetOperation(function(e2,tp2)
      if Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
        local x=Duel.SelectCards(tp2,Duel.GetMatchingGroup(nil,1-tp2,LOCATION_HAND,0,nil),1,1)
        if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
        return
      end
      local t=Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if t and Duel.CanPayEna(tp2,"{U}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{U}") then aux.AddPower(e2,t,-8000) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  lb:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(lb)
end
