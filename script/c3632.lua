-- WX24-P4-052 羅原姫　Ｌａ
-- 【自】：このシグニがバニッシュされたとき、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【自】：このシグニがアタックしたとき、そのアタック終了時、対戦相手のパワー8000以下のシグニ１体を対象とし、このシグニをバニッシュしてもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil),1,1)
    if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  -- 라이프 버스트가 먼저 끝난 뒤 어택 종료(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local fid=h:GetFieldID()
    -- [まで] 「そのアタック終了時」
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_ATTACK_END)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2,eg) local a=eg:GetFirst() return a and a:GetFieldID()==fid end)
    e1:SetOperation(function(e2,tp2)
      local m=aux.BanishPowerLimit(e,8000)
      local tc=Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=m end,tp2,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if not tc or not h:IsLocation(LOCATION_SIGNI) or h:GetFieldID()~=fid or not Duel.SelectYesNo(tp2) then return end
      if Duel.Banish(h)>0 then Duel.Banish(tc) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
