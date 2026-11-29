-- WXEX2-71 並英の規則　ホウジンザン
-- 【自】《ターン１回》：あなたのシグニ１体が正面以外のシグニゾーンにアタックしたとき、ターン終了時まで、そのシグニは【ランサー】を得る。
-- 【出】英知＝２：あなたのエナゾーンからレベル３以下の＜英知＞のシグニ１枚を対象とし、それを場に出す。
-- 【起】英知＝５《ターン１回》《緑×0》：あなたの他の＜英知＞のシグニ１体を対象とし、ターン終了時まで、それは「【常】：このシグニは、このシグニの正面以外の対戦相手のシグニゾーンにもアタックできる。」を得る。
local s,id=GetID()
s.eichi=aux.ClassFilter(0,RACE_EICHI)
function s.initial_effect(c)
  -- 치어 존의 시그니가 어택했을 때도(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:IsSigni() and x:GetControler()==tp and Duel.GetAttackZone()~=nil
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,x,EFFECT_LANCER) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.EichiCon(2))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return s.eichi(x) and x:GetLevel()<=3 end,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  -- 쓸 때만 英知=5를 본다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCondition(aux.EichiCon(5))
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.eichi,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_ATTACK_ZONE) end
  end)
  c:RegisterEffect(e3)
end
