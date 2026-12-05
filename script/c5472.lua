-- WXDi-P09-027 ドーナ『がんばれ！』
-- 【出】：あなたのデッキの上からカードを４枚見る。その中からあなたのセンタールリグと共通する色を持つシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 여러 색이면 하나라도 맞으면 된다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local col=aux.CenterColor(tp)
    local _,rest=aux.ExcavateToHand(tp,4,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
