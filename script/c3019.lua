-- WX18-069 羅星　≡タネガスペ≡
-- 【常】：このカードがデッキか手札かトラッシュにあるかぎり、あなたの能力か効果１つによってこのシグニのレベルを参照する場合、レベル４として扱ってもよい。
-- 【出】：あなたのデッキの一番上を公開する。それがレベル４のシグニの場合、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 레벨 4로 다뤄도 된다(aux.RefLevel)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ANY_LEVEL)
  e1:SetValue(1<<4)
  e1:SetRange(LOCATION_MDECK+LOCATION_HAND+LOCATION_TRASH)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:GetCount()==0 then return end
    local hits=g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==4 end,nil)
    local hit=hits:GetCount()>0
    for x in hits:Iter() do Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e2)
end
