-- WXDi-P06-049 中装　ミカガミ
-- 【自】：あなたのルリグ１体がアタックしたとき、アップ状態のこのシグニをダウンしてもよい。そうした場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 2체면 각각(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:GetControler()==tp and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) or not h:IsUp() or not Duel.SelectYesNo(tp) then return end
    Duel.Down(h)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e1)
end
