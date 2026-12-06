-- WXDi-P15-038 アルフォウアイスバーグ
-- 【出】：対戦相手のデッキの上からカードを８枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 7장 이하면 모두(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,8)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
