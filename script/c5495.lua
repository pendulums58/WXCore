-- WXDi-P09-061 紅魔　ディアボロス
-- 【自】：このシグニがアタックしたとき、対戦相手のパワー10000以下のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【出】：あなたは手札をすべて捨てる。
-- （コストのない【出】能力は発動しないことを選べない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(aux.BanishPowerTarget(10000))
  e1:SetOperation(function(e,tp)
    if not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}") then return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e1)
  -- 패가 0장이어도 낼 수 있고 아무 일도 없다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
end
