-- WXDi-P15-039 アルフォウジェラシー
-- 【出】：次の対戦相手のターンの間、対戦相手はパワー12000以上のシグニを新たに場に出せない。（すでに場にあるシグニはこの効果の影響を受けない）
-- 【出】：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 장 밖에서 새로 낼 때의 파워로 본다. 이미 장에 있는 것·나온 뒤 12000 이상이 되는 것은 그대로(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local now=Duel.GetTurnCount()
    local nxt=Duel.GetTurnPlayer()==tp and now+1 or now+2
    -- [の間] 次の対戦相手のターンの間
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_PLAY)
    e1:SetTargetRange(0,LOCATION_HAND+LOCATION_TRASH+LOCATION_ENA+LOCATION_MDECK+LOCATION_LIFE+LOCATION_CHECK)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:GetPower()>=12000 end)
    e1:SetCondition(function() return Duel.GetTurnCount()==nxt end)
    e1:SetReset(RESET_PHASE+PHASE_END,nxt-now+1)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
