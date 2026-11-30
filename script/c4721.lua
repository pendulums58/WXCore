-- WXDi-D02-18AT 【アシスト】リゼ　レベル２
-- 【出】：あなたのデッキの上からカードを５枚見る。その中から＜バーチャル＞のシグニを２枚まで場に出し、残りを好きな順番でデッキの一番下に置く。それらのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 덱이 5장보다 적으면 남은 만큼(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    for _=1,2 do
      local x=Duel.SelectCards(tp,g:Filter(function(y) return aux.ClassFilter(0,RACE_VIRTUAL)(y) and y:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
      if not x then break end
      Duel.PutOnField(x,tp,true)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
