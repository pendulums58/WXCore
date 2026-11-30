-- WXK09-088 コードアート　Ｌ・Ｅ・Ｄ
-- 【出】《緑》：あなたのデッキの一番上を公開する。それが＜電機＞のシグニの場合、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{G}")
  e1:SetOperation(function(e,tp,eg)
    local g=aux.RevealTop(tp,1)
    if g:GetCount()==0 then return end
    for x in g:Iter() do if (function(x) return x:IsSigni() and x:IsClass(0,RACE_DENKI) end)(x) then Duel.SendToHand(x) end end
  end)
  c:RegisterEffect(e1)
end
