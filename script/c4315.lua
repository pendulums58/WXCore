-- WX26-P1-052 ミュウ　－　ワーム
-- 【出】：このターンと次のターンの間、対戦相手は中央のシグニゾーンに新たにシグニを配置できない。
-- 【出】：対戦相手の中央のシグニゾーンにあるシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local zs=Duel.GetSigniZones(1-tp)
    local cz=zs[2]
    if not cz then return end
    -- [の間] このターンと次のターンの間、対戦相手は中央のシグニゾーンに新たにシグニを配置できない
    local zl=Effect.CreateEffect(e:GetHandler())
    zl:SetType(EFFECT_TYPE_FIELD)
    zl:SetCode(EFFECT_ZONE_LOCK)
    zl:SetTargetRange(0,1)
    zl:SetValue(cz)
    zl:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(zl,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsInZone("signi_center") end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-5000) end
  end)
  c:RegisterEffect(e2)
end
