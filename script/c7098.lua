-- WXK11-027 舞踏の小悪　サユラギ
-- 【常】：あなたのトラッシュにカードが１８枚以上ないかぎり、このシグニはアタックできない。
-- 【自】：このシグニがアタックしたとき、対戦相手は自分のシグニ１体を対象とし、それをトラッシュに置く。
-- 【起】《ダウン》：各プレイヤーは自分のデッキの上からカードを３枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 능력을 잃으면 제한도 없다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_CANNOT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()<18 end)
  c:RegisterEffect(e1)
  -- 상대가 자기 시그니를 대상으로 고른다. 「効果を受けない」 시그니를 골라도 된다(FAQ 1·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(1-tp,Card.IsSigni,1-tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(aux.SelfDownCost)
  e3:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do Duel.SendToTrash(Duel.GetDecktopGroup(p,3),REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
