-- WXDi-P15-095 翠英　マキトミ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、それのレベル１につきあなたのエナゾーンからそれと同じレベルの緑のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。（例えば、レベル３のシグニを対象とした場合、レベル３の緑のシグニ３枚をトラッシュに置く）
local s,id=GetID()
function s.initial_effect(c)
  -- 레벨 N이면 레벨 N의 초록 시그니 N장(예: 레벨 3 → 3장)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lv=tc:GetLevel()
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) and x:GetLevel()==lv end,tp,LOCATION_ENA,0,nil)
    if lv<1 or g:GetCount()<lv or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,lv,lv),REASON_EFFECT)==lv and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
