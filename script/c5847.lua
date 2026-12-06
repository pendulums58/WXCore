-- WXDi-P14-078 電音部　白金煌
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜電音部＞のシグニがある場合、対戦相手のレベル１のシグニ１体を対象とし、あなたのエナゾーンから＜電音部＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  -- 2장이면 서로 「他の」를 채운다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp
      and Duel.GetMatchingGroup(function(x) return s.denon(x) and x~=e:GetHandler() end,tp,LOCATION_SZONE,0,nil):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(s.denon,tp,LOCATION_ENA,0,nil):GetCount()>=1) or not Duel.SelectYesNo(tp) then return end
    if (Duel.SendToTrash(Duel.SelectCards(tp,Duel.GetMatchingGroup(s.denon,tp,LOCATION_ENA,0,nil),1,1),REASON_EFFECT)==1) and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
