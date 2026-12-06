-- WXDi-P14-083 電音部　犬吠埼紫杏
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー5000以下のシグニ１体を対象とし、手札から＜電音部＞のシグニを１枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  -- 한 번에 1장만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(s.denon,tp,LOCATION_HAND,0,nil):GetCount()>0) or not Duel.SelectYesNo(tp) then return end
    if (Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,s.denon),REASON_EFFECT+REASON_DISCARD)>0) and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
