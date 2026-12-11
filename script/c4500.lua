-- WXDi-CP01-021 【アシスト】月ノ美兎　レベル２【永遠】
-- 【出】：あなたのトラッシュからすべてのカードをデッキに加えてシャッフルし、あなたのデッキの上からカードを１６枚トラッシュに置く。
-- 【出】：あなたのトラッシュからシグニを２枚まで対象とし、それらを場に出す。
-- （複数の【出】能力は好きな順番で発動できる）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
    if g:GetCount()>0 then Duel.SendToDeckShuffle(g,tp) else aux.ShuffleDeck(tp) end
    local t=Duel.GetDecktopGroup(tp,16)
    if t:GetCount()>0 then Duel.SendToTrash(t,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
    end
  end)
  c:RegisterEffect(e2)
end
