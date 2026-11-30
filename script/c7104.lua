-- WXK11-033 羅原　Ａｍｌ
-- 【自】：あなたが赤のスペルを使用したとき、ターン終了時まで、このシグニは「【常】：対戦相手の効果によってバニッシュされない。」を得る。対戦相手のセンタールリグがレベル４以上の場合、追加でターン終了時まで、このシグニは【ダブルクラッシュ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 그 스펠이 처리된 뒤 발동한다. 컷인으로 먼저 바니시될 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_USE_CARD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep) local x=eg:GetFirst() return ep==tp and x:IsType(TYPE_SPELL) and x:IsColor(COLOR_RED) end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] ターン終了時まで
    aux.GrantKeyword(e,h,EFFECT_BANISH_IMMUNE):SetValue(function(e2,sc,sp) return sp~=e2:GetHandlerPlayer() end)
    local oc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if oc and oc:GetLevel()>=4 then aux.GrantKeyword(e,h,EFFECT_DOUBLE_CRUSH) end
  end)
  c:RegisterEffect(e1)
end
