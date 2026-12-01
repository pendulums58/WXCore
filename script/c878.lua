-- WXDi-P02-070 大罠　ウソスイ
-- 【出】：あなたのシグニゾーンに裏向きのカードがある場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- (2021-03-26 誤表記 수정: 奏像：トリック → 奏武：トリック. 클래스는 카드 데이터)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(nil,tp,LOCATION_SEED+LOCATION_TRAP,0,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
