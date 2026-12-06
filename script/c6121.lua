-- WXEX2-08 不敗・遊月・伍
-- 【自】：このルリグがアタックしたとき、対戦相手は《無》《無》を支払ってもよい。そうしなかった場合、そのアタックの間、対戦相手は【ガード】ができない。
-- 【出】《赤》《赤》《緑》《緑》：次の対戦相手のターン終了時まで、あなたはゲームに敗北しない。
-- 【起】《ターン１回》エクシード１：【エナチャージ２】をする。その後、あなたのエナゾーンから＜龍獣＞のシグニを３枚まで対象とし、それらを場に出す。
-- 【起】《ターン２回》エクシード１：エナゾーンにあるカード１枚を対象とし、それをゲームから除外する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    if Duel.CanPayEna(p,"{C}{C}") and Duel.SelectYesNo(p) then
      Duel.SendToTrash(Duel.SelectEnaCost(p,"{C}{C}"),REASON_COST)
      return
    end
    -- [まで] 「そのアタックの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_GUARD)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_ATTACK)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}{R}{G}{G}")
  e2:SetOperation(function(e,tp)
    -- [まで] 次の対戦相手のターン終了時まで. 상대 턴에 쓰면 그 턴 끝까지(FAQ 2)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_LOSE)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
  -- 에나 차지로 놓인 카드도 대상(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1)
  e3:SetExceedCost(1)
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,2)
    local g=Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_ENA,0,0,3,nil)
    for x in g:Iter() do Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e3)
  -- 어느 쪽 에나든(FAQ 3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_LRIG)
  e4:SetCountLimit(2)
  e4:SetExceedCost(1)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,LOCATION_ENA,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Exclude(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e4)
end
