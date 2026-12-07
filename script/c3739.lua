-- WX25-CP1-025 夏空のウィッシュリスト
-- あなたのデッキの上からカードを５枚見る。その中から＜ブルアカ＞のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。その後、この方法で白の＜ブルアカ＞のカードを１枚以上手札に加えた場合、対戦相手のパワー10000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local sg,rest=aux.ExcavateToHand(tp,5,ba,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if sg:Filter(function(x) return x:IsColor(COLOR_WHITE) end,nil):GetCount()==0 then return end
    -- 있으면 강제(FAQ 1)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
