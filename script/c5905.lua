-- WXDi-P15-043 ハナレ//スパイクス
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュからそれぞれ共通する色を持つシグニ２枚を対象とし、それらを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 2장을 대상으로 할 수 없으면 1장도 내지 않는다(FAQ 2). 하나만 낼 수 있으면 고른 쪽을(FAQ 3). 무색끼리는 공통 색이 없다(FAQ 4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,2)
    if top:GetCount()>0 then Duel.SendToTrash(top,REASON_EFFECT) end
    Duel.SetSelectCheck(function(g)
      local a=g:GetFirst()
      local b=g:Filter(function(x) return x~=a end,nil):GetFirst()
      return g:GetCount()==2 and a:GetColor()&b:GetColor()~=0
    end)
    local g=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,2,2,nil)
    if g:GetCount()<2 then return end
    for x in Duel.SelectOrder(tp,g):Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e1)
end
