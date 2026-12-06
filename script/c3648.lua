-- WX24-P4-068 延命の選定
-- 対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。あなたの場にレベル４以上のルリグがいる場合、代わりに対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
local function lv4(tp) return Duel.GetMatchingGroup(function(x) return x:GetLevel()>=4 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=aux.BanishPowerLimit(e,lv4(tp) and 10000 or 8000)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
