-- WXDi-P06-054 コードアート　Dンドウバ
-- 【自】：このシグニが《コードアート　ララ・ルー//メモリア》にライズされたとき、対戦相手のパワー5000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【常】：このカードの上にある赤のシグニは 「【自】：このシグニがバニッシュされたとき、このシグニをエナゾーンから手札に加えてもよい。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_RISEN)
  e1:SetCondition(function() local x=Duel.GetRiser() return x and x:IsCardName(5304) end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}") and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_BANISHED)
  g:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_ENA) and Duel.SelectYesNo(tp) then Duel.SendToHand(h) end
  end)
  -- [の間] 【常】 시그니의 아래에 있을 때
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and x:IsSigni() and x:IsColor(COLOR_RED) end)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
end
