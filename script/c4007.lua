-- WX25-P2-041 回転競技
-- あなたのデッキの上からカードを５枚見る。その中から＜遊具＞のシグニを１枚まで公開し手札に加え、＜遊具＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。その後、あなたの＜遊具＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のパワー10000以下のシグニ１体を対象とし、それをエナゾーンに置く。」を得る。
local s,id=GetID()
local yugu=aux.ClassFilter(0,RACE_YUGU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local a=Duel.SelectCards(tp,g:Filter(yugu,nil),0,1)
      if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
      local x=Duel.SelectCards(tp,g:Filter(function(y) return yugu(y) and y:IsLocation(LOCATION_MDECK) and Duel.CanPutAll(Group.CreateGroup(y),tp) end,nil),0,1):GetFirst()
      if x then Duel.PutOnField(x,tp) end
      local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    -- 그 후의 대상은 처리 중에 고른다. 방금 낸 시그니도 된다(FAQ 1)
    local tc=Duel.SelectTarget(tp,yugu,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if not tc then return end
    -- [まで] ターン終了時まで
    local gr=Effect.CreateEffect(e:GetHandler())
    gr:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    gr:SetDescription(aux.Stringid(id,0))
    gr:SetCode(EVENT_ATTACK)
    gr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    gr:SetOperation(function(e2)
      local t=Duel.GetFirstTarget()
      if t and t:IsRelateToEffect(e2) then Duel.SendToEna(t,REASON_EFFECT) end
    end)
    gr:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(gr)
  end)
  c:RegisterEffect(e1)
end
