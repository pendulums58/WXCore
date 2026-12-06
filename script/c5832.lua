-- WXDi-P14-060 羅菌　みこみこ//フェゾーネ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手の手札を１枚見ないで選び、対戦相手はそのカードを公開する。あなたはそのカードを捨てさせてもよい。そうした場合、対戦相手はカードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    local x=Duel.SelectCards(tp,h,1,1):GetFirst()
    Duel.RevealCards(Group.CreateGroup(x))
    if Duel.SelectYesNo(tp) and Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)>0 then Duel.Draw(1-tp,1) end
  end)
  c:RegisterEffect(e1)
end
