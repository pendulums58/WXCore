-- WXDi-P03-055 紅魔　ビフロンス
-- 【自】《ターン１回》：あなたのシグニ１体がコストか効果によって場からトラッシュに置かれたとき、カードを１枚引き、手札を１枚捨てる。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 이것 자신이 놓여도 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    if r&(REASON_COST+REASON_EFFECT)==0 then return false end
    return eg:Filter(function(x) return x:IsSigni() and x:IsPreviousLocation(LOCATION_SZONE) and x:GetPreviousControler()==tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
