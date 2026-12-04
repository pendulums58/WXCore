-- WXDi-P07-052 聖魔　ハイティ//メモリア
-- 【自】《ターン１回》：あなたのライフクロス１枚がクラッシュされるかトラッシュに置かれたとき、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 크러시는 체크 존으로 가는 때. 라이프 버스트와는 같은 플레이어의 트리거라 순서를 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LIFE_LEFT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local x=eg:GetFirst()
    return ep==tp and x and x:IsLocation(LOCATION_CHECK+LOCATION_TRASH)
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
