-- WX25-P2-039 バヨネット・ショット
-- あなたのデッキの上からカードを５枚見る。その中から＜武勇＞のシグニを１枚まで公開し手札に加え、＜武勇＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。ターン終了時まで、この方法で場に出たシグニは【アサシン（凍結状態のパワー12000以下のシグニ）】を得る。
local s,id=GetID()
local buyu=aux.ClassFilter(0,RACE_BUYU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(buyu,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local x=Duel.SelectCards(tp,g:Filter(function(y) return buyu(y) and y:IsLocation(LOCATION_MDECK) and Duel.CanPutAll(Group.CreateGroup(y),tp) end,nil),0,1):GetFirst()
    if x and Duel.PutOnField(x,tp) then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_ASSASSIN)
      e1:SetValue(function(e2,y) return y and y:IsSigni() and y:IsFrozen() and y:GetPower()<=12000 end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(e1)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
