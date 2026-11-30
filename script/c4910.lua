-- WXDi-P01-009 アキノ＊グッド
-- 【出】：あなたのデッキの上からカードを７枚見る。その中から白と赤のシグニをそれぞれ１枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 덱이 7장보다 적으면 남은 만큼(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,7)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local picked=Group.CreateGroup()
    for _,col in ipairs({COLOR_WHITE,COLOR_RED}) do
      local x=Duel.SelectCards(tp,g:Filter(function(y) return y:IsSigni() and y:IsColor(col) and not picked:IsContains(y) end,nil),0,1):GetFirst()
      if x then picked:AddCard(x) end
    end
    if picked:GetCount()>0 then
      Duel.RevealCards(picked)
      Duel.SendToHand(picked)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
  end)
  c:RegisterEffect(e1)
end
