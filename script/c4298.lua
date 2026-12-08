-- WX26-P1-035 ハロー・ゴースト
-- あなたのデッキの上からカードを５枚見る。その中から＜怪異＞のシグニを１枚まで公開し手札に加え、＜怪異＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。その後、あなたの＜怪異＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のパワー10000以下のシグニ１体を対象とし、それを手札に戻す。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local f=aux.ClassFilter(0,RACE_KAII)
      local c1=g:Filter(f,nil)
      if c1:GetCount()>0 then
        local sg=Duel.SelectCards(tp,c1,0,1)
        if sg:GetCount()>0 then Duel.RevealCards(sg) Duel.SendToHand(sg,REASON_EFFECT) end
      end
      local c2=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and f(x) end,nil)
      if c2:GetCount()>0 then
        local sg=Duel.SelectCards(tp,c2,0,1):GetFirst()
        if sg then Duel.PutOnField(sg,tp) end
      end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    local tc=Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KAII),tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if tc then
      -- [まで] ターン終了時まで【自】を得る
      local g2=Effect.CreateEffect(e:GetHandler())
      g2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g2:SetCode(EVENT_ATTACK)
      g2:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp2,0,LOCATION_SZONE,1,1,nil)
      end)
      g2:SetOperation(function(e2)
        local t2=Duel.GetFirstTarget()
        if t2 and t2:IsLocation(LOCATION_SZONE) then Duel.SendToHand(t2,REASON_EFFECT) end
      end)
      tc:GrantEffect(g2,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e1)
end
