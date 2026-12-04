-- WXDi-P04-072 壱ノ遊　タカオニ
-- 【出】《無》：あなたのエナゾーンからレベル２のシグニ１枚を対象とし、それと場にあるこのシグニの場所を入れ替える。（それの【出】能力は発動する）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==2 end,tp,LOCATION_ENA,0,1,1,nil)
  end)
  -- 센터 루리그 레벨을 넘으면 바꿀 수 없다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local h=e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e)) or not h:IsLocation(LOCATION_SIGNI) then return end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not lc or tc:GetLevel()>lc:GetLevel() or not tc:IsLimitOk(tp) then return end
    local zone
    for _,n in ipairs{"signi_left","signi_center","signi_right"} do if h:IsInZone(n) then zone=n end end
    if Duel.SendToEna(h)==0 then return end
    Duel.PutOnField(tc,tp,false,false,false,zone)
  end)
  c:RegisterEffect(e1)
end
