-- WX26-P1-082 コードライド　サファリバス
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜乗機＞のシグニがある場合、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー5000以下のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
-- ②対戦相手のパワー10000以下のシグニ１体を対象とし、あなたのアップ状態のセンタールリグ１体をダウンしてもよい。そうした場合、それをバニッシュする。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_JOUKI) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    local lim=(m==0) and 5000 or 10000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    if e:GetLabel()==0 then
      if Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}") then
        Duel.Banish(tc,REASON_EFFECT)
      end
    else
      local lg=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG,0,nil)
      if lg:GetCount()>0 and Duel.SelectYesNo(tp) then
        local lc=lg:GetFirst()
        if lc then Duel.Down(lc,REASON_EFFECT) if lc:IsDown() then Duel.Banish(tc,REASON_EFFECT) end end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e2)
end
