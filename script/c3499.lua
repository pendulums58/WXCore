-- WX24-P2-092 コードメイズ　アバケイ
-- 【自】《ターン１回》：あなたのメインフェイズの間、あなたの他の＜迷宮＞のシグニ１体が場に出たとき、対戦相手の場にあるすべてのシグニを好きなように配置し直す。
-- 【出】《黒》《無》：あなたのトラッシュから＜迷宮＞のシグニ１枚を対象とし、それを手札に加える。
-- ライフバースト：あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니와 같이 나와도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local h=e:GetHandler()
    return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN
      and eg:Filter(function(x) return x~=h and x:IsSigni() and x:GetControler()==tp and x:IsClass(0,RACE_MEIKYU) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) Duel.Rearrange(tp,1-tp,false) end)
  c:RegisterEffect(e1)
  -- 코스트로 낸 카드도 고를 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_MEIKYU),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
