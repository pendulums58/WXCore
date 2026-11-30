-- WXDi-P00-024 【アシスト】リゼ　レベル１’
-- 【出】：あなたのデッキの上からカードを７枚見る。その中から黒の＜バーチャル＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 덱이 7장보다 적으면 남은 만큼(FAQ 1)
  e1:SetOperation(function(e,tp)
    local f=function(x) return aux.ClassFilter(0,RACE_VIRTUAL)(x) and x:IsColor(COLOR_BLACK) end
    local _,rest=aux.ExcavateToHand(tp,7,f,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
