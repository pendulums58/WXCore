-- WX26-P1-TK03A コードイート　チョコスプレー
-- 【常】：これにアクセされているシグニは「【自】：このシグニがアタックしたとき、パワーがこのシグニのパワー以下の対戦相手のシグニ１体を対象とし、《緑》《緑》《無》を支払ってもよい。そうした場合、それをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetCode(EVENT_ATTACK)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local pw=e:GetHandler():GetPower()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=pw end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) and Duel.CanPayEna(tp,"{G}{G}{C}") and Duel.SelectYesNo(tp) then
      if Duel.PayEna(tp,"{G}{G}{C}") then Duel.Banish(tc,REASON_EFFECT) end
    end
  end)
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
