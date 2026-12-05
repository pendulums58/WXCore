-- WXDi-P09-030 ドーナ『輝いてる！』
-- 【出】：あなたの手札からシグニ１枚を場に出す。そのシグニの【出】能力は発動しない。
-- 【出】《白》《無》：あなたの手札からシグニ１枚を場に出す。そのシグニの【出】能力は発動しない。
-- 【出】《無》《無》《無》：あなたのデッキの上からカードを５枚見る。その中からシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- （【出】能力は発動する順番を選べる）
local s,id=GetID()
function s.initial_effect(c)
  -- 발동은 강제지만 내지 않아도 된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(s.put)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}{C}")
  e2:SetOperation(s.put)
  c:RegisterEffect(e2)
  -- 먼저 발동해 패에 넣은 시그니를 위 능력으로 낼 수 있다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetEnaCost("{C}{C}{C}")
  e3:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,Card.IsSigni,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e3)
end
function s.put(e,tp)
  local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_HAND,0,nil)
  local x=Duel.SelectCards(tp,g,0,1):GetFirst()
  if x then Duel.PutOnField(x,tp,true) end
end
