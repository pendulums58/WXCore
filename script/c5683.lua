-- WXDi-P12-072 幻水　イシガメ//ディソナ
-- 【常】：あなたの手札が対戦相手より２枚以上多いかぎり、このシグニのパワーは＋2000される。
-- 【自】：あなたのアタックフェイズ開始時、手札から《ディソナアイコン》のカードを１枚捨ててもよい。そうした場合、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local tp=e:GetHandlerPlayer()
    return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()+2
  end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD)>0 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
end
