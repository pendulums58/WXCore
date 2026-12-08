-- WX26-P1-070 幻怪　アマノジャク
-- 【常】：あなたの＜怪異＞のシグニは「【自】：あなたのアタックフェイズ開始時、対戦相手のパワー3000以下のシグニ１体を対象とし、手札から白のカードを１枚捨ててもよい。そうした場合、それを手札に戻す。」を得る。
-- 【起】《ターン１回》《コインアイコン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=3000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    local f=function(x) return x:IsColor(COLOR_WHITE) end
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then
      local dg=Duel.SelectDiscard(tp,1,1,f)
      if dg:GetCount()==1 and Duel.SendToTrash(dg,REASON_EFFECT+REASON_DISCARD) then
        Duel.SendToHand(tc,REASON_EFFECT)
      end
    end
  end)
  -- [の間] あなたの＜怪異＞のシグニは【自】を得る
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsClass(0, RACE_KAII) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
  end)
  c:RegisterEffect(e2)
end
