-- WXDi-D07-019 コードアンチ　オベリスク
-- 【自】：このシグニに【ソウル】が付いたとき、あなたか対戦相手のデッキの上からカードを２枚トラッシュに置く。
-- 【出】《黒》《赤》《無》《無》：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。その後、場に出たそれよりパワーの低い対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_SOUL_ATTACHED)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) end)
  e1:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.STR.YOU,aux.STR.OPPONENT)==0 and tp or 1-tp
    Duel.SendToTrash(Duel.GetDecktopGroup(p,2),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  -- 코스트로 낸 카드도 대상(FAQ 2). 낸 시그니의 【出】은 이 효과를 끝까지 처리한 뒤(FAQ 3), 【常】 수정은 바로 반영(FAQ 4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}{R}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.PutOnField(tc,tp) then return end
    local pw=tc:GetPower()
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetPower()<pw end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then Duel.Banish(x) end
  end)
  c:RegisterEffect(e2)
end
