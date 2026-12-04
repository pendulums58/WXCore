-- WXDi-P04-005 イノセントバトル (ピース)
-- （ピースはあなたの場にルリグが３体いると使用できる）
-- あなたか対戦相手は自分のトラッシュにあるすべてのカードをデッキに加えてシャッフルする。あなたはカードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  -- 누가 하는지는 쓴 플레이어가 고른다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 and tp or 1-tp
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,p,LOCATION_TRASH,0,nil),p)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e1)
end
