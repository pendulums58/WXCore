-- WX25-P2-076 コードアート　Yキソバキ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①対戦相手のエナゾーンにカードが２枚以上ある場合、あなたのエナゾーンから＜電機＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- ②このシグニが覚醒状態で対戦相手のエナゾーンにカードが３枚以上ある場合、対戦相手は自分のエナゾーンからカード２枚を選びトラッシュに置く。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local ena=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local mine=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_ENA,0,nil)
      if ena:GetCount()<2 or mine:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
      Duel.SendToTrash(Duel.SelectCards(tp,mine,1,1),REASON_EFFECT)
      Duel.SendToTrash(Duel.SelectCards(1-tp,Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil),1,1),REASON_EFFECT)
    elseif e:GetHandler():IsAwakened() and ena:GetCount()>=3 then
      Duel.SendToTrash(Duel.SelectCards(1-tp,ena,2,2),REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
