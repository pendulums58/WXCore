-- WXDi-P16-048 夢限紅天姫　ゼウシアス
-- 【チーム】＜夢限少女＞
-- 【チーム自】：このシグニがアタックしたとき、以下の３つから２つまで選ぶ。
-- ①次の対戦相手のターン終了時まで、このシグニは【シャドウ】を得る。（このシグニは対戦相手によって対象にされない）
-- ②対戦相手のパワー8000以下のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをバニッシュする。
-- ③対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  -- 둘을 먼저 고르고 위에서부터(FAQ 2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"夢限少女") end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    if m&1~=0 and h:IsLocation(LOCATION_SZONE) then
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
    end
    if m&2~=0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,8000) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) and aux.Discard(tp,1)>0 then Duel.Banish(tc) end
    end
    if m&4~=0 then
      local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
      if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD) end
    end
  end)
  c:RegisterEffect(e1)
end
