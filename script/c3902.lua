-- WX25-P1-044 ゴースト・オブ・クロック
-- あなたのデッキの上からカードを５枚見る。その中から＜怪異＞のシグニを１枚まで公開し手札に加え、＜怪異＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。ターン終了時まで、この効果で場に出たシグニは【アサシン（パワー10000以下のシグニ）】を得る。
-- （【アサシン（パワー10000以下のシグニ）】を持つシグニがアタックすると、正面のシグニがパワー10000以下の場合、バトルをせず対戦相手にダメージを与える）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local kaii=g:Filter(aux.ClassFilter(0,RACE_KAII),nil)
    local a=Duel.SelectCards(tp,kaii,0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,kaii:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    if b then Duel.PutOnField(b,tp) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if not (b and b:IsLocation(LOCATION_SIGNI)) then return end
    -- [まで] ターン終了時まで 【アサシン（パワー10000以下のシグニ）】
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=10000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    b:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
