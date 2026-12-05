-- WXDi-P09-072 翠英　フレミング
-- 【自】：あなたのアタックフェイズ開始時、あなたのライフクロスが５枚の場合、【エナチャージ１】をする。４枚の場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()
    if n==5 then Duel.EnaCharge(tp,1) elseif n==4 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
