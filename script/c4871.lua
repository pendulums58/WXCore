-- WXDi-P00-043 コード２４３４　夢月ロア
-- 【出】：あなたのデッキの上からカードを２枚見る。その中から《コード２４３４　アルス・アルマル》１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local ARS=4540  -- コード２４３４　アルス・アルマル
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) s.look(tp,2,function(x) return x:GetCode()==ARS end,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp) s.look(tp,3,Card.IsSigni,2) end)
  c:RegisterEffect(e2)
end
function s.look(tp,n,f,max)
  local _,rest=aux.ExcavateToHand(tp,n,f,0,max,true)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
end
