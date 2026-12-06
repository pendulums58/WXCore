-- WX24-P2-033 能龍隠爪
-- 対戦相手のパワー12000以下のシグニ１体を対象とし、対戦相手が《無》《無》を支払わないかぎり、それをバニッシュする。あなたのデッキの上からカードを５枚見る。その中から＜龍獣＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and not (Duel.CanPayEna(1-tp,"{C}{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}{C}")) then Duel.Banish(tc) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_RYUJU),nil),0,2)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
