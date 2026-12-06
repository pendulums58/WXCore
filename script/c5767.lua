-- WXDi-P13-078 アイン＝コノトキ//ディソナ
-- 【自】：このシグニがアタックしたとき、あなたの場にパワー10000以上の《ディソナアイコン》のシグニがある場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) and x:GetPower()>=10000 end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e1)
end
