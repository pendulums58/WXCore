-- WXDi-P12-043 アイヤイ　ブレイキング
-- 【出】：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- 【出】《緑》《無》《無》：対戦相手のシグニ１体と対戦相手のエナゾーンからシグニ１枚を対象とし、それらの場所を入れ替える。この方法で場に出たシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] このターン、次に
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{G}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    s.a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    s.b=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
  end)
  -- 그 시그니를 낼 수 없으면(레벨·리미트·【ライズ】) 바꾸지 않는다(FAQ 1)
  e2:SetOperation(function(e,tp)
    local a,b=s.a,s.b
    if not (a and b and a:IsRelateToEffect(e) and b:IsRelateToEffect(e) and a:IsLocation(LOCATION_SIGNI)) then return end
    local lc=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LRIG,0,nil):GetFirst()
    if not lc or b:GetLevel()>lc:GetLevel() or not b:IsLimitOk(1-tp) or b:HasRiseIcon() then return end
    local zone
    for _,n in ipairs{"signi_left","signi_center","signi_right"} do if a:IsInZone(n) then zone=n end end
    if Duel.SendToEna(a)==0 then return end
    Duel.PutOnField(b,1-tp,true,false,false,zone)
  end)
  c:RegisterEffect(e2)
end
