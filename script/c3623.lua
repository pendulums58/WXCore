-- WX24-P4-041 アルフォウローズドール
-- 【出】：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。それの【出】能力は発動しない。
-- 【出】《無》：各プレイヤーは自分のデッキの上からカードを４枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 아래 능력으로 늘어난 트래시도 대상으로 할 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp,true) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,4),REASON_EFFECT)
    Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,4),REASON_EFFECT)
  end)
  c:RegisterEffect(e2)
end
