-- WXDi-P11-065 羅原　ThO２
-- 【出】手札を１枚捨てる：あなたのデッキの上からカードを３枚見る。その中から＜原子＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(1))
  e1:SetOperation(function(e,tp)
    local f=aux.ClassFilter(0,RACE_GENSHI)
    local n=Duel.GetDecktopGroup(tp,3):Filter(f,nil):GetCount()>0 and 1 or 0
    local _,rest=aux.ExcavateToHand(tp,3,f,n,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
