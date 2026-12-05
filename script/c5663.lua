-- WXDi-P12-044 幻怪姫　ドーナ//ディソナ
-- 【常】：対戦相手のターンの間、あなたの他の《ディソナアイコン》のシグニのパワーを＋3000する。
-- 【自】：あなたのルリグ１体がアタックしたとき、あなたのアップ状態の《ディソナアイコン》のシグニ２体をダウンし《白》《無》を支払ってもよい。そうした場合、そのルリグをアップし、ターン終了時まで、そのルリグは能力を失う。
local s,id=GetID()
function s.dis(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x~=e:GetHandler() and s.dis(x) end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()==tp and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST)
  end)
  e2:SetOperation(function(e,tp,eg)
    local l=eg:GetFirst()
    local g=Duel.GetMatchingGroup(function(x) return s.dis(x) and x:IsUp() end,tp,LOCATION_SIGNI,0,nil)
    if g:GetCount()<2 or not Duel.CanPayEna(tp,"{W}{C}") or not Duel.SelectYesNo(tp) then return end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)
    if not Duel.PayEna(tp,"{W}{C}") or not l:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    Duel.Up(l)
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    l:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
end
