-- WXDi-P03-039 幻獣神　コッコ・ルピコ
-- 【常】：このシグニが中央のシグニゾーンにあるかぎり、あなたのルリグにグロウするためのコストは《無×1》減る。
-- 【自】《ターン１回》：あなたのターンの間、あなたのルリグがグロウしたとき、対戦相手のパワー8000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_REDUCE_COST)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:IsType(TYPE_LRIG+TYPE_ASSIST_LRIG) end)
  e1:SetCondition(function(e) return e:GetHandler():IsInZone("signi_center") end)
  e1:SetEnaCost("{C}")
  e1:SetValue(1)
  c:RegisterEffect(e1)
  -- 센터·어시스트 모두(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_GROW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) return ep==tp and Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
