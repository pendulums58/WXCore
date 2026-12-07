-- WX25-P1-059 大罠　トロイ
-- 【起】《ターン１回》《緑×0》：対戦相手のシグニ１体と、対戦相手のエナゾーンからそれと同じレベルのシグニ１枚を対象とし、それらの場所を入れ替える。この方法で場に出たシグニの【出】能力は発動しない。
-- 【起】《緑》《無》：ターン終了時まで、このシグニは【アサシン（パワー12000以上のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 【ライズ】 시그니는 바꿀 수 없다(FAQ 2: 둘 다 그대로)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then
      local lv=x:GetLevel()
      Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetLevel()==lv end,tp,0,LOCATION_ENA,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets()
    local x=g:Filter(function(y) return y:IsLocation(LOCATION_SIGNI) end,nil):GetFirst()
    local y=g:Filter(function(z) return z:IsLocation(LOCATION_ENA) end,nil):GetFirst()
    if not (x and y and x:IsRelateToEffect(e) and y:IsRelateToEffect(e)) or not Duel.CanPutInstead(y,x) then return end
    local z=x:GetZone()
    Duel.SendToEna(x)
    Duel.PutOnField(y,1-tp,true,false,true,z)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetEnaCost("{G}{C}")
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで 【アサシン（パワー12000以上のシグニ）】(FAQ 1)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()>=12000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
