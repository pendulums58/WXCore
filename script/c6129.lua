-- WXEX2-16 五型開　緑姫
-- 【自】：あなたのアタックフェイズ開始時、あなたのすべての緑のシグニをアップし、あなたのエナゾーンから対象のシグニを１枚まで手札に加える。
-- 【自】《ターン１回》：あなたのシグニ１体がアタックしたとき、あなたの緑のシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
-- 【起】エクシード５：あなたのルリグトラッシュからすべての緑のアーツをルリグデッキに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 초록 시그니가 없어도 에나에서 패로(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    Duel.Up(Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,nil))
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if x then Duel.SendToHand(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 어택한 그 시그니여도 된다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:IsSigni() and x:GetControler()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(5)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) and x:IsColor(COLOR_GREEN) end,tp,LOCATION_LTRASH,0,nil)
    if g:GetCount()>0 then Duel.SendToLrigDeck(g) end
  end)
  c:RegisterEffect(e3)
end
