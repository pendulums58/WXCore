-- WX24-D4-15 幻闘獣　ミスザク
-- 【出】《緑》：ターン終了時まで、このシグニは【ランサー（パワー5000以下のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 바니시한 시그니가 파워 5000 이하일 때만 크러시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{G}")
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで
    local k=Effect.CreateEffect(h)
    k:SetType(EFFECT_TYPE_SINGLE)
    k:SetCode(EFFECT_LANCER)
    k:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=5000 end)
    k:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(k)
  end)
  c:RegisterEffect(e1)
end
