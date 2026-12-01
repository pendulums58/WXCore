-- WXDi-P02-009 勇気へ前進　アキノ
-- 【チーム】＜No Limit＞
-- 【チーム常】：対戦相手のターンの間、あなたの中央のシグニゾーンにあるシグニのパワーを＋2000する。
-- 【出】：カードを１枚引き【エナチャージ１】をする。
-- 【起】《ゲーム１回》アップ状態のレベル２のルリグ２体をダウンする：対戦相手のシグニを２体まで対象とし、手札から《ガードアイコン》を持つカードを１枚捨ててもよい。そうした場合、それらを手札に戻す。
local s,id=GetID()
s.team="No Limit"
function s.initial_effect(c)
  -- [の間] 【チーム常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsInZone("signi_center") end)
  e1:SetCondition(function(e) local p=e:GetHandlerPlayer() return Duel.IsTeam(p,s.team) and Duel.GetTurnPlayer()~=p end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 덱이 1장이면 뽑기만(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsUp() and x:GetLevel()==2 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_COST)
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  -- 패에 돌려보내는 것은 대상으로 한 시그니(FAQ 3)
  e3:SetOperation(function(e,tp)
    local f=function(x) return x:HasGuardIcon() end
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,f),REASON_EFFECT+REASON_DISCARD)==0 then return end
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e3)
end
