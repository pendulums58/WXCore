-- WX24-P3-075 蒼魔　マーメイド
-- 【出】：あなたのデッキの上からカードを３枚トラッシュに置く。この方法で＜悪魔＞のシグニ３枚がトラッシュに置かれた場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱이 없으면 뽑지 못하고 리프레시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    Duel.SendToTrash(g,REASON_EFFECT)
    local n=g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsSigni() and x:IsClass(0,RACE_AKUMA) end,nil):GetCount()
    if n==3 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
