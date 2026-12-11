-- WXDi-D05-017 羅星　ジャコビニ
-- 【自】：あなたのアタックフェイズ開始時、このシグニの正面のシグニが凍結状態の場合、《青》《青》《無》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    local f=e:GetHandler():GetFrontCard()
    return Duel.GetTurnPlayer()==tp and f~=nil and f:IsFrozen()
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.CanPayEna(tp,"{U}{U}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{U}{U}{C}") then
      aux.GrantKeyword(e,h,EFFECT_ASSASSIN)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
