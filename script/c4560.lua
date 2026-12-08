-- WXDi-CP02-009 砂狼シロコ[ドローン召喚：火力支援]
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたのエナゾーンにカードが２枚以上置かれていた場合、あなたのシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、ターン終了時まで、それは【Ｓランサー】を得る。
-- 【起】《ゲーム１回》《緑×0》：【エナチャージ３】をする。その後、あなたのエナゾーンからカードを１枚まで対象とし、それを手札に加える。
-- 【絆起】《ターン１回》《無》：あなたのエナゾーンからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetEnaPlacedThisTurn(tp):GetCount()>=2 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{G}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}{C}") then
      -- [まで] ターン終了時まで
      aux.GrantKeyword(e,tc,EFFECT_S_LANCER)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,3)
    local tc=Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{C}")
  e3:SetCondition(aux.BondCon())
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
