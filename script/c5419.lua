-- WXDi-P08-023 タマ・ばいぶる
-- 【出】：あなたのデッキの上からカードを７枚見る。その中からシグニを１枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 7장 이하면 있는 만큼. 아래에 놓이면 리프레시하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local got,rest=aux.ExcavateToHand(tp,7,Card.IsSigni,0,1,true)
    if got:GetCount()>0 then Duel.RevealCards(got) end
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
  end)
  c:RegisterEffect(e1)
end
