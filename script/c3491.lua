-- WX24-P2-083 コードメイズ　フラワーアーチ
-- 【常】：このシグニが中央のシグニゾーンにあるかぎり、このシグニのパワーは＋4000される。
-- 【出】：対戦相手の場にあるすべてのシグニを好きなように配置し直す。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return e:GetHandler():IsInZone("signi_center") end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  -- 대상이 아니라 【シャドウ】도 옮긴다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.Rearrange(tp,1-tp,false) end)
  c:RegisterEffect(e2)
end
