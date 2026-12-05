-- WXDi-P11-038 アン - 彩リ
-- 【出】：あなたのターンの場合、次の対戦相手のターン終了時まで、このルリグは「【常】：あなたのシグニのパワーを＋10000する。」を得る。
-- 【出】：対戦相手のターンの場合、ターン終了時まで、このルリグは「【常】：あなたのシグニは【シャドウ】を得る。」を得る。
-- （【シャドウ】を持つシグニは対戦相手によって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  -- 뒤에 나온 시그니도 받는다(FAQ 1). 루리그가 장을 떠나면(새 객체) 끝난다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    -- [の間] 【常】 次の対戦相手のターン終了時まで
    local g=s.grant(e,tp,EFFECT_UPDATE_POWER)
    g:SetValue(10000)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetOperation(function(e,tp)
    -- [の間] 【常】 ターン終了時まで
    local g=s.grant(e,tp,EFFECT_SHADOW)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e2)
end
-- 「このルリグは『【常】：あなたのシグニ…』を得る」: 이 루리그가 같은 객체로 있는 동안만
function s.grant(e,tp,code)
  local h=e:GetHandler()
  local fid=h:GetFieldID()
  local g=Effect.CreateEffect(h)
  g:SetType(EFFECT_TYPE_FIELD)
  g:SetCode(code)
  g:SetTargetRange(LOCATION_SZONE,0)
  g:SetTarget(function(ef,x) return x:IsSigni() end)
  g:SetCondition(function() return h:GetFieldID()==fid and h:IsLocation(LOCATION_ASSIST+LOCATION_LRIG) end)
  return g
end
