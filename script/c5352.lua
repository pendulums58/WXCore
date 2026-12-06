-- WXDi-P07-030 メル・インビジブル
-- 【出】：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- 【出】手札を２枚捨てる：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- 【出】《緑》《無》《無》：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- 모두 발동하면 다음 3번까지(FAQ 1). 「クラッシュする」 효과는 막지 못한다(FAQ 3)
  for i=1,3 do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if i==2 then e1:SetCost(aux.DiscardCost(2)) end
    if i==3 then e1:SetEnaCost("{G}{C}{C}") end
    e1:SetOperation(function(e,tp)
      -- [の間] このターン. 한 번 쓰면 사라진다
      local e2=Effect.CreateEffect(e:GetHandler())
      e2:SetType(EFFECT_TYPE_FIELD)
      e2:SetCode(EFFECT_NO_DAMAGE)
      e2:SetProperty(EFFECT_FLAG_NEXT_USE)
      e2:SetTargetRange(1,0)
      e2:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e2,tp)
    end)
    c:RegisterEffect(e1)
  end
end
