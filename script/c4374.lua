-- WXDi-P15-074 羅菌　みこみこ//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたが《コインアイコン》を合計１枚以上支払っていた場合、対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。このターンにあなたが《コインアイコン》を合計５枚以上支払っていた場合、代わりにターン終了時まで、それのパワーを－8000する。
-- 【起】《ターン１回》《コインアイコン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 조건을 채우면 대상을 먼저 고르고 《黒》를 낼지 정한다. 5장 이상이어도 《黒》는 낸다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetCoinsPaid(tp)>=1 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{B}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{B}") and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,Duel.GetCoinsPaid(tp)>=5 and -8000 or -5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-2000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
