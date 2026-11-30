-- WXK11-072 堕落の砲女　メツマ
-- 【出】：各プレイヤーは自分のデッキの上からカードを３枚トラッシュに置く。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 강제. 덱이 2장 이하면 있는 만큼, 리프레시는 처리가 끝난 뒤(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do Duel.SendToTrash(Duel.GetDecktopGroup(p,3),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
