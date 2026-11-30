-- WXK11-021 炎魔の先駆　アークゲイン
-- 【常】：あなたのターンの間、あなたのシグニはライフバーストではない対戦相手のシグニの効果を受けない。
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、場にあるシグニが持つレベルが合計３種類以上ある場合、それをバニッシュする。
-- 【出】《赤》《無》：あなたのデッキからレベル３以下のシグニ１枚を探して場に出し、デッキをシャッフルする。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_IMMUNE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(function(e,sc,sp,burst) return sp~=e:GetHandlerPlayer() and sc and sc:IsSigni() and not burst end)
  c:RegisterEffect(e1)
  -- 양쪽 장의 시그니 레벨의 가짓수(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lv,n={},0
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,nil):Iter() do
      if not lv[x:GetLevel()] then lv[x:GetLevel()]=true n=n+1 end
    end
    if n>=3 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetEnaCost("{R}{C}")
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,function(y) return y:IsSigni() and y:IsLevelBetween(0,3) end,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e4:SetOperation(aux.BanishOp)
  c:RegisterEffect(e4)
end
