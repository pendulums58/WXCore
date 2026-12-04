-- WXDi-P06-037 幻水姫　エルドラ//メモリア
-- 【常】：このシグニのパワーはあなたの手札２枚につき＋1000される。
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを３枚見る。その中から【ライフバースト】を持つカードを好きな枚数公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 5장이면 ＋2000(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e) return 1000*(Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_HAND,0,nil):GetCount()//2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp) s.LookTake(tp,3,Card.IsLifeBurst,0,3) end)
  c:RegisterEffect(e2)
end
-- 「デッキの上からカードをｎ枚見る。その中から…を（ｍ枚まで）手札に加え、残りを好きな順番でデッキの一番下に置く」. min은 고를 수 있으면 반드시
function s.LookTake(tp,n,filter,min,max)
  local g=Duel.GetDecktopGroup(tp,n)
  local k=math.min(min,g:Filter(filter or function() return true end,nil):GetCount())
  local got,rest=aux.ExcavateToHand(tp,n,filter,k,max,true)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  return got
end
