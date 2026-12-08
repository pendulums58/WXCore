-- WX26-P1-TK02A コードイート　ステーキソース
-- 【常】：これにアクセされているシグニは「【自】：このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、【エナチャージ１】をする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetCode(EVENT_BANISHED)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return ep==1-tp and (r&REASON_BATTLE)~=0 and Duel.GetReasonCard()==e:GetHandler()
  end)
  g:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  -- [の間] これにアクセされているシグニは【自】を得る
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_ACCE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetAcceHost() end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
end
