-- WXDi-P14-033 ママ♥お片付け
-- 【出】：あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルし、デッキの一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 트래시가 비어도 섞고 맨 위를 라이프 클로스 맨 위에(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
