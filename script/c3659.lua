-- WX24-P4-079 幻獣　ヘラジカ
-- 【自】：あなたのアタックフェイズ開始時、あなたの＜地獣＞のシグニ１体を対象とし、ターン終了時まで、それのパワーを＋5000する。
-- 【出】《緑》《緑》：ターン終了時まで、このシグニは【ランサー（パワー10000以下のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_CHIJU),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,5000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{G}{G}")
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで 【ランサー（パワー10000以下のシグニ）】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LANCER)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=10000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
