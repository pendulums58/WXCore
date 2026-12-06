-- WXDi-P16-032 凛々！！ガブリエラ
-- 【出】：あなたのデッキの上からカードを３枚見る。その中からレベル１とレベル２とレベル３のシグニをそれぞれ１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 레벨마다 1장까지, 하나만이어도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local pick=Group.CreateGroup()
    for lv=1,3 do
      local x=Duel.SelectCards(tp,g:Filter(function(y) return y:IsSigni() and y:GetLevel()==lv end,nil),0,1):GetFirst()
      if x then pick:AddCard(x) end
    end
    if pick:GetCount()>0 then
      Duel.RevealCards(pick)
      Duel.SendToHand(pick)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
