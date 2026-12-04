-- WXDi-P04-051 大装　ロンゴミニアド
-- 【自】：あなたのルリグ１体がアタックしたとき、あなたのアップ状態の白のシグニ３体をダウンし《白》を支払ってもよい。そうした場合、そのルリグをアップし、ターン終了時まで、そのルリグは能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x:GetControler()==tp and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST)
  end)
  e1:SetOperation(function(e,tp,eg)
    local l=eg:GetFirst()
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SZONE,0,nil)
    if g:GetCount()<3 or not Duel.CanPayEna(tp,"{W}") or not Duel.SelectYesNo(tp) then return end
    Duel.Down(Duel.SelectCards(tp,g,3,3),REASON_COST)
    if not Duel.PayEna(tp,"{W}") or not l:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    Duel.Up(l)
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    l:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
