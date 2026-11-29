-- WX21-034 幻竜　タルボ
-- 【自】：あなたのアタックフェイズ開始時、レゾナではないあなたの＜龍獣＞のシグニ１体を対象とし、《赤》か《緑》を支払ってもよい。そうした場合、ターン終了時まで、このシグニはレベル２であることを除き、それと同じカードになる。（カード名、色、限定条件、クラス、テキスト、パワー、アイコンが変化する）
-- ライフバースト：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:IsType(TYPE_RESONA) and x:IsClass(0,RACE_RYUJU) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local h,tc=e:GetHandler(),Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SZONE)) then return end
    local r,g=Duel.CanPayEna(tp,"{R}"),Duel.CanPayEna(tp,"{G}")
    if not (r or g) or not Duel.SelectYesNo(tp) then return end
    local cost=(r and g) and (Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 and "{R}" or "{G}") or (r and "{R}" or "{G}")
    Duel.SendToTrash(Duel.SelectEnaCost(tp,cost),REASON_COST)
    -- [まで] ターン終了時まで 그것과 같은 카드가 되고, 레벨은 2
    Duel.BecomeCopy(h,tc:GetOriginalCode(),RESET_PHASE+PHASE_END)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_CHANGE_LEVEL)
    e1:SetValue(2)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
