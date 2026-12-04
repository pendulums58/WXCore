-- WXDi-P05-067 羅原　Ｈ２
-- 【自】：このシグニがライズされたとき、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【出】《青》：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_RISEN)
  e1:SetOperation(function(e,tp) s.Blind(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{U}")
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
-- 「対戦相手の手札をＮ枚見ないで選び、捨てさせる」: 버린 묶음
function s.Blind(tp,n)
  local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
  local k=math.min(n,h:GetCount())
  if k==0 then return Group.CreateGroup() end
  local g=Duel.SelectCards(tp,h,k,k)
  Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
  return g
end
