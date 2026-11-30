-- WX20-011 カーニバル　―ＴＮ―
-- 【出】：あなたのデッキの一番上を公開する。それがレベル４のシグニの場合、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:GetCount()==0 then return end
    local hits=g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==4 end,nil)
    local hit=hits:GetCount()>0
    for x in hits:Iter() do Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e1)
end
