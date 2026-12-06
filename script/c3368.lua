-- WX24-P1-026 緩絃朗笛
-- あなたのデッキの上からカードを５枚見る。その中から＜地獣＞のシグニを１枚まで公開し手札に加え、＜地獣＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。ターン終了時まで、この方法で場に出たシグニは【ランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=aux.ClassFilter(0,RACE_CHIJU)
    local a=Duel.SelectCards(tp,g:Filter(f,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,g:Filter(function(x) return f(x) and x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    if b then Duel.PutOnField(b,tp) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if b and b:IsLocation(LOCATION_SIGNI) then aux.GrantKeyword(e,b,EFFECT_LANCER) end
  end)
  c:RegisterEffect(e1)
end
