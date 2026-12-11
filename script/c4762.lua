-- WXDi-D05-014 蒼魔　スクリュー・カーミラ
-- 【出】：対戦相手のシグニ１体を対象とし、それを凍結する。あなたのデッキの上からカードを２枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 없어도 뒷부분은 한다(FAQ 2), 강제(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,2),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
end
