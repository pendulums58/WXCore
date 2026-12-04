-- WXDi-P05-059 コードアート　Ｒンニング
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のエナゾーンにカードが２枚以上ある場合、手札から赤のスペルを１枚捨ててもよい。そうした場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュから赤のスペル１枚を対象とし、《赤》を支払ってもよい。そうした場合、それを手札に加える。
local s,id=GetID()
s.red=function(x) return x:IsType(TYPE_SPELL) and x:IsColor(COLOR_RED) end
function s.initial_effect(c)
  -- 2장 이상인지는 발동할 때 본다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local ena=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if ena:GetCount()<2 or Duel.GetMatchingGroup(s.red,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,s.red),REASON_EFFECT+REASON_DISCARD)>0 then
      Duel.SendToTrash(Duel.SelectCards(1-tp,ena,1,1),REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  -- 대상을 먼저 고른다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.red,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}") and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
