-- WX26-P1-055 紅将姫　サナユキ
-- 【ライズ】あなたの＜武勇＞のシグニ１体の上に置く
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《純燃の記憶　リル》がいる場合、対戦相手のシグニ１体を対象とし、あなたのエナゾーンから＜武勇＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,function(x) return x:IsClass(0, RACE_BUYU) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:GetCode()==4288 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_BUYU) end,tp,LOCATION_ENA,0,nil)
    if eg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local sg=Duel.SelectCards(tp,eg,1,1)
      if sg:GetCount()>0 and Duel.SendToTrash(sg,REASON_EFFECT) then
        Duel.Banish(tc,REASON_EFFECT)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e2)
end
