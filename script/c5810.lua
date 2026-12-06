-- WXDi-P14-037 グズ子～アピール～
-- 【出】：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法で場に出たシグニのパワーと同じだけ－（マイナス）する。
local s,id=GetID()
function s.initial_effect(c)
  -- 레벨·리미트 제한은 지킨다(FAQ 1). 내지 못하면 －도 없다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if not (x and Duel.PutOnField(x,tp) and x:IsLocation(LOCATION_SZONE)) then return end
    local p=x:GetPower()
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc and p>0 then aux.AddPower(e,tc,-p) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
