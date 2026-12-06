-- WX24-P1-028 イビル・プラン
-- あなたのデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュからシグニを３枚まで対象とし、それらを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    -- 「その後」의 대상은 그때 고른다: 방금 놓은 카드도 된다(FAQ 1)
    for x in Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,3,nil):Iter() do Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
end
