-- WXDi-P00-064 蒼将　カンネイ
-- 【常】：あなたの手札が４枚以上あるかぎり、このシグニのパワーは＋３０００され、このシグニは【シャドウ（スペル）】を得る。
-- 【自】：このシグニが対戦相手のシグニ１体をバニッシュしたとき、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local con=function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_HAND,0,nil):GetCount()>=4 end
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(con)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 스펠의 라이프 버스트로도 대상이 되지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(con)
  e2:SetValue(function(e,x) return x:IsType(TYPE_SPELL) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_BANISHED)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(function(e,tp,eg,ep) return ep~=tp and Duel.GetBanisher()==e:GetHandler() end)
  e3:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e3)
end
