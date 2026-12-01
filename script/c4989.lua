-- WXDi-P02-017 MC.LION-DIG
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からあなたのセンタールリグと共通する色を持つシグニと、センタールリグではないあなたのいずれかのルリグと共通する色を持つシグニを、それぞれ１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 덱이 5장보다 적으면 남은 만큼(FAQ 1). 무색은 어느 루리그와도 공통하지 않는다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local center=aux.CenterColor(tp)
    local others=0
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ASSIST,0,nil):Iter() do others=others|x:GetColor() end
    local picked=Group.CreateGroup()
    for _,col in ipairs({center,others}) do
      local x=Duel.SelectCards(tp,g:Filter(function(y) return y:IsSigni() and y:GetColor()&col~=0 and not picked:IsContains(y) end,nil),0,1):GetFirst()
      if x then picked:AddCard(x) end
    end
    if picked:GetCount()>0 then
      Duel.RevealCards(picked)
      Duel.SendToHand(picked)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
