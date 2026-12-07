-- WX25-P3-038 サモン・ラビラント
-- あなたのデッキの上からカードを５枚見る。その中から＜迷宮＞のシグニを１枚まで公開し手札に加え、＜迷宮＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。ターン終了時まで、この効果で場に出たシグニは「【自】：このシグニがアタックしたとき、対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。それが能力を持たない場合、代わりにそれをトラッシュに置く。」を得る。
local s,id=GetID()
local cls=aux.ClassFilter(0,RACE_MEIKYU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    local put=nil
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local a=Duel.SelectCards(tp,g:Filter(cls,nil),0,1)
      if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
      local x=Duel.SelectCards(tp,g:Filter(function(y) return cls(y) and y:IsLocation(LOCATION_MDECK) and Duel.CanPutAll(Group.CreateGroup(y),tp) end,nil),0,1):GetFirst()
      if x and Duel.PutOnField(x,tp) then put=x end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    local tc=put
    if not (tc and tc:IsLocation(LOCATION_SIGNI)) then return end
    -- [まで] ターン終了時まで
    local gr=Effect.CreateEffect(e:GetHandler())
    gr:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    gr:SetDescription(aux.Stringid(id,0))
    gr:SetCode(EVENT_ATTACK)
    gr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    gr:SetOperation(function(e2) local t=Duel.GetFirstTarget() if t and t:IsRelateToEffect(e2) then if t:HasAbility() then Duel.SendToHand(t,REASON_EFFECT) else Duel.SendToTrash(t,REASON_EFFECT) end end end)
    gr:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(gr)
  end)
  c:RegisterEffect(e1)
end
