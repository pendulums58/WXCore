-- WX25-CP1-TK2A 給食推進車両
-- 【常】：これの上にある《鰐渕アカリ（正月）》のレベルを＋１し、パワーを＋10000する。
-- 【常】：これの上にある《鰐渕アカリ（正月）》は「【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。」を得る。
-- （このクラフトの上にあるシグニが場を離れるとこのクラフトはゲームから除外される）
local s,id=GetID()
local AKARI=3792  -- 《鰐渕アカリ（正月）》
local function host_akari(e,x) return x==e:GetHandler():GetHost() and x:IsCardName(AKARI) end
function s.initial_effect(c)
  -- [の間] 【常】 시그니 아래에 있을 때만
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_LEVEL)
  e1:SetRange(LOCATION_UNDER)
  e1:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e1:SetTarget(host_akari)
  e1:SetValue(1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e2:SetTarget(host_akari)
  e2:SetValue(10000)
  c:RegisterEffect(e2)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetRange(LOCATION_SIGNI)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") and tc:IsRelateToEffect(e) then
      aux.AddPower(e,tc,-5000)  -- [まで] ターン終了時まで
    end
  end)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EFFECT_GRANT)
  e3:SetRange(LOCATION_UNDER)
  e3:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e3:SetTarget(host_akari)
  e3:SetLabelObject(g)
  c:RegisterEffect(e3)
end
