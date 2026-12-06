-- WX24-P2-035 ステーショナリー・ワン
-- あなたのデッキの上からカードを５枚見る。その中から＜遊具＞のシグニを１枚まで公開し手札に加え、＜遊具＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの効果で場に出たシグニのレベル１につき－5000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 손에 넣지 않고 장에만 내도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=aux.ClassFilter(0,RACE_YUGU)
    local a=Duel.SelectCards(tp,g:Filter(f,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,g:Filter(function(x) return f(x) and x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    if b then Duel.PutOnField(b,tp) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if not (b and b:IsLocation(LOCATION_SIGNI)) then return end
    local lv=b:GetLevel()
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc and lv>0 then aux.AddPower(e,tc,-5000*lv) end
  end)
  c:RegisterEffect(e1)
end
