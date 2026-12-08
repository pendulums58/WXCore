-- WX26-P1-086 コードライド　フライングカー
-- 【自】：このシグニがアタックしたとき、対戦相手のパワー12000以下のシグニ１体を対象とし、あなたのアップ状態のセンタールリグ１体をダウンしてもよい。そうした場合、それをバニッシュする。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》《コインアイコン》：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    local lg=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG,0,nil)
    if lg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local lc=lg:GetFirst()
      if lc then Duel.Down(lc,REASON_EFFECT) if lc:IsDown() then Duel.Banish(tc,REASON_EFFECT) end end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(3)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
