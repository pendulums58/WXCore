-- WX25-P3-115 凶魔　バフォメット
-- 【常】：あなたのトラッシュにカードが５枚以上あるかぎり、このシグニのパワーは＋4000される。
-- 【出】：あなたのデッキの上からカードを３枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_UPDATE_POWER)
  e0:SetRange(LOCATION_SIGNI)
  e0:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()>=5 end)
  e0:SetValue(4000)
  c:RegisterEffect(e0)
  -- 강제(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT) end)
  c:RegisterEffect(e2)
end
