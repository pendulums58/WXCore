-- WX25-P3-048 フレッシュ・エンハンス
-- 手札をすべて捨て、カードを３枚引く。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 패가 없어도 뽑는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local hand=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hand:GetCount()>0 then Duel.SendToTrash(hand,REASON_EFFECT+REASON_DISCARD) end
    Duel.Draw(tp,3)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
