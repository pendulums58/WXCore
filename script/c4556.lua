-- WXDi-CP02-005 連邦生徒会
-- あなたのデッキの上からカードを３枚見る。その中から＜ブルアカ＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。この方法で公開した生徒との絆を獲得する。
local s,id=GetID()
local function ba_sig(x) return x:IsSigni() and x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local sg,rest=aux.ExcavateToHand(tp,3,ba_sig,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    local tc=sg:GetFirst()
    if tc then Duel.GainBond(tp,tc:GetCode()) end
  end)
  c:RegisterEffect(e1)
end
