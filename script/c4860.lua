-- WXDi-P00-028 【アシスト】アンジュ　レベル２’
-- 【出】：あなたの手札から＜バーチャル＞のシグニ１枚を場に出す。それの【出】能力は発動しない。
-- 【出】《無》《無》：あなたの手札から＜バーチャル＞のシグニ１枚を場に出す。それの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  for i,cost in ipairs({nil,"{C}{C}"}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost then e1:SetEnaCost(cost) end
    e1:SetOperation(s.op)
    c:RegisterEffect(e1)
  end
end
function s.op(e,tp)
  local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_VIRTUAL),tp,LOCATION_HAND,0,nil)
  local x=Duel.SelectCards(tp,g,1,1):GetFirst()
  if x then Duel.PutOnField(x,tp,true) end
end
