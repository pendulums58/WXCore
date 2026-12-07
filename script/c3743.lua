-- WX25-CP1-031 喰積の 前にいささか
-- あなたのデッキの上からカードを５枚見る。その中から＜ブルアカ＞のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。その後、この方法で黒の＜ブルアカ＞のカードを１枚以上手札に加えた場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local sg,rest=aux.ExcavateToHand(tp,5,ba,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if sg:Filter(function(x) return x:IsColor(COLOR_BLACK) end,nil):GetCount()==0 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
