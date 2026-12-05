-- WXDi-P12-035 エルドラ！バースト・ラッシュ！
-- 【出】：このターン、次にあなたのライフバーストが発動する場合、代わりにそのライフバーストは二度発動する。
-- 【出】ライフクロス１枚をクラッシュする：あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트를 둘 가진 카드면 처음 발동하는 것만(FAQ 1). 아래 【出】의 크러시와 순서는 고른다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] このターン、次に
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DOUBLE_BURST)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  -- 코스트로 크러시한 카드의 라이프 버스트는 이 처리 뒤에 발동한다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetLifetopGroup(tp,1):GetCount()>0 end
    Duel.Crush(tp,1)
  end)
  e2:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
