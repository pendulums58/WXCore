-- WXDi-P09-041 羅輝石　インディゴライト
-- 【常】：あなたのトラッシュに＜宝石＞のシグニが５枚以上あるかぎり、このシグニのパワーは＋3000される。
-- 【自】《ターン１回》：あなたの＜宝石＞のシグニ１体がバニッシュされたとき、対戦相手は手札を１枚捨てる。
-- 【起】《ターン１回》手札を１枚捨てる：あなたのデッキの上からカードを２枚見る。その中からカード１枚を手札に加え、残りをトラッシュに置く。
-- ライフバースト：カードを２枚引く。あなたの手札から＜宝石＞のシグニを１枚まで場に出す。
local s,id=GetID()
s.gem=aux.ClassFilter(0,RACE_HOUSEKI)  -- ＜宝石＞のシグニ
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(s.gem,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()>=5 end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 이 시그니 자신이 바니시돼도(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) local x=eg:GetFirst() return ep==tp and x and x:IsClass(0,RACE_HOUSEKI) end)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
  -- 1장은 반드시 패에(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCost(aux.DiscardCost(1))
  e3:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,2,nil,1,1,true)
    if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(s.gem,tp,LOCATION_HAND,0,nil),0,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e4)
end
