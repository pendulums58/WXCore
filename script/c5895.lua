-- WXDi-P15-031 リメンバ・スクライイング
-- 【出】：あなたのデッキの上からカードを４枚見る。その中からあなたのセンタールリグと共通する色を持つシグニと、あなたのセンタールリグと共通する色を持たないシグニをそれぞれ１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 무색(《サーバント ＃》)은 「共通する色を持たない」 쪽으로만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local col=aux.CenterColor(tp)
    local a=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:GetColor()&col~=0 end,nil),0,1)
    local b=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:GetColor()&col==0 end,nil),0,1)
    a:Merge(b)
    if a:GetCount()>0 then
      Duel.RevealCards(a)
      Duel.SendToHand(a)
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
