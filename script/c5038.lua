-- WXDi-P02-077 幻水　オオミズゴケ
-- 【自】：あなたのアタックフェイズ開始時、あなたの手札が６枚以上ある場合、《緑》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【ランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 얻은 뒤 패가 줄어도 남는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=6 end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not Duel.CanPayEna(tp,"{G}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}") then return end
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
