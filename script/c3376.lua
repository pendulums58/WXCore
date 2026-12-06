-- WX24-P1-036 タマ・ほわいと
-- （このカードはレベル１のアシストルリグからしかグロウできない）
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からレベル２以下のシグニを２枚まで場に出し、残りを好きな順番でデッキの一番下に置く。それらのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- 능력 줄 0은 괄호 규칙 설명이다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    for x in Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsLevelBetween(0,2) end,nil),0,2):Iter() do Duel.PutOnField(x,tp,true) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
