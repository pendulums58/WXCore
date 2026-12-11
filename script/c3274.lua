-- WX24-D1-11 小闘装　ククリ
-- 【自】：あなたのターン終了時、このターンにあなたが白のアーツを使用していた場合、あなたの白のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    if Duel.GetTurnPlayer()~=tp then return false end
    for x in Duel.GetUsedCards(tp):Iter() do if x:IsType(TYPE_ARTS) and x:IsColor(COLOR_WHITE) then return true end end
    return false
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 내 턴 끝 → 다음 상대 턴 끝 = 엔드 2번
    local p=Effect.CreateEffect(e:GetHandler())
    p:SetType(EFFECT_TYPE_SINGLE)
    p:SetCode(EFFECT_UPDATE_POWER)
    p:SetValue(4000)
    p:SetReset(RESET_PHASE+PHASE_END,2)
    tc:RegisterEffect(p)
  end)
  c:RegisterEffect(e1)
end
