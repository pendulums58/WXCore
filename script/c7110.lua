-- WXK11-039 羅菌　サメカンユ
-- 【自】《ターン１回》：いずれかのプレイヤーのライフバーストが発動したとき、【エナチャージ１】をする。
-- 【自】《ターン１回》：アタックフェイズの間、あなたが【エナチャージ】をしたとき、レベル３以下のシグニ１体を対象とし、それをアップするかダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LIFEBURST)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  -- 강제. 업 상태의 시그니를 업해도 된다(「アップ状態になったとき」는 아니다, FAQ 2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_ENA)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetPhase()~=PHASE_ATTACK or rp~=tp then return false end
    for x in eg:Iter() do if x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_MDECK) then return true end end
    return false
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=3 end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.STR.UP,aux.STR.DOWN)==0 then Duel.Up(tc) else Duel.Down(tc) end
  end)
  c:RegisterEffect(e2)
end
