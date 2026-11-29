-- WX12-006 緑肆ノ遊　フリーフォール
-- 【出現条件】《メインフェイズアイコン》合計３枚の＜遊具＞のシグニをあなたの手札とエナゾーンからトラッシュに置く
-- 【自】《ターン１回》：このシグニがアタックしたとき、あなたのシグニ１体を対象とし、それをアップする。
-- 【自】：あなたのシグニ１体がアップ状態になったとき、このシグニをアップする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddResonaProc(c,3,function(x) return x:IsSigni() and (x:IsClass(0,RACE_YUGU)) end,LOCATION_HAND+LOCATION_ENA)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCountLimit(1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Up(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_UP)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep) return ep==tp and eg:GetFirst():IsSigni() end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Up(h) end
  end)
  c:RegisterEffect(e2)
end
