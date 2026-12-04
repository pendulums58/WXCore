-- WXDi-P06-035 紅魔姫　シヴァ
-- 【自】：あなたのメインフェイズ以外でこのシグニが場を離れたとき、カードを１枚引く。
-- 【出】：手札をすべて捨てる。その後、この方法でカードを２枚捨てた場合、対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。３枚以上捨てた場合、代わりに対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 에나 페이즈에 에나로 보내도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetCondition(function(e,tp) return not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN) end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 강제(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local n=h:GetCount()>0 and Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) or 0
    if n<2 then return end
    local lim=n==2 and aux.BanishPowerLimit(e,10000) or nil
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and (not lim or x:GetPower()<=lim) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
