-- WXDi-P03-027 バン＝ソロ
-- 【出】：あなたのシグニ１体を対象とし、ターン終了時まで、それは【ランサー】を得る。
-- 【出】《無》：次の対戦相手のターン終了時まで、このルリグは「【常】：対戦相手は中央のシグニゾーンにあるシグニでアタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  -- 나중에 중앙 시그니 존에 나온 시그니도 어택할 수 없다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 次の対戦相手のターン終了時まで 얻는 【常】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_CANNOT_ATTACK)
    e1:SetRange(LOCATION_ASSIST+LOCATION_LRIG)
    e1:SetTargetRange(0,LOCATION_SZONE)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:IsInZone("signi_center") end)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
