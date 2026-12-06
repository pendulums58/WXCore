-- WX24-P1-065 コードアート　Sヨクセンキ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①手札を１枚捨ててもよい。そうした場合、対戦相手は手札を１枚捨てる。
-- ②手札からスペルを１枚捨ててもよい。そうした場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    local f=m==1 and function(x) return x:IsType(TYPE_SPELL) end or nil
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,f),REASON_EFFECT+REASON_DISCARD)
    if m==0 then aux.Discard(1-tp,1) return end
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
end
