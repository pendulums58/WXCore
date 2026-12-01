-- WXDi-P02-049 コードメイズ　トトリサ
-- 【自】《ターン１回》：対戦相手のシグニ１体が場からトラッシュに置かれたとき、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대의 리무브도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:IsSigni() and x:IsPreviousLocation(LOCATION_SZONE) and x:GetPreviousControler()~=tp end,nil):GetCount()>0
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
