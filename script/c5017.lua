-- WXDi-P02-051 羅星　キルキヌス
-- 【出】《無》：あなたのデッキの上からカードを５枚見る。その中からレベル１のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}")
  -- 덱이 5장보다 적으면 남은 만큼(FAQ 1)
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,function(x) return x:IsSigni() and x:GetLevel()==1 end,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
