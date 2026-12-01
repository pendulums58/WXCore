-- WXDi-P03-057 コードライド　トラックミキサ
-- 【起】《ダウン》：このシグニをあなたの他の赤のシグニ１体の下に置く。
-- 【常】：このカードの上にある赤のシグニのパワーを＋2000する。
-- ライフバースト：対戦相手のパワー12000以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,h),1,1):GetFirst()
    if x then Duel.PutUnder(x,h) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 이 카드 위의 적색 시그니
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and x:IsSigni() and x:IsColor(COLOR_RED) end)
  e2:SetValue(2000)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(aux.BanishPowerTarget(12000))
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
