-- WXDi-P02-027 タマゴ＝ドラムロール
-- 【出】：対戦相手のすべてのシグニをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상으로 하지 않으므로 【シャドウ】도 다운한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.Down(g) end
  end)
  c:RegisterEffect(e1)
end
