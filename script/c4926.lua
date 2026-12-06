-- WXDi-P01-025 バン＝ダカーポ
-- 【出】：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- 【出】《緑》《無》：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- 둘 다 발동하면 두 번 막는다. 【ダブルクラッシュ】도 대미지 1번(FAQ 1·2)
  for i,cost in ipairs({false,"{G}{C}"}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost then e1:SetEnaCost(cost) end
    e1:SetOperation(function(e,tp)
      -- [の間] このターン、次に
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_NO_DAMAGE)
      e1:SetProperty(EFFECT_FLAG_NEXT_USE)
      e1:SetTargetRange(1,0)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end)
    c:RegisterEffect(e1)
  end
end
