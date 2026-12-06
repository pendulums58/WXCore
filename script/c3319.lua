-- WXDi-P14-063 幻獣　緑子//フェゾーネ
-- 【常】：あなたのエナゾーンに緑のカードが３枚以上あるかぎり、このシグニのパワーは＋4000される。
-- 【自】：このシグニがアタックしたとき、各プレイヤーは【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_GREEN) end,e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>=3
  end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    Duel.EnaCharge(1-tp,1)
  end)
  c:RegisterEffect(e2)
end
