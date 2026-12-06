-- WXDi-P14-064 弍ノ遊　アイヤイ//フェゾーネ
-- 【自】：このシグニがアタックしたとき、このシグニのパワー以下の対戦相手のシグニ１体を対象とし、それとこのシグニをエナゾーンに置いてもよい。（このシグニをエナゾーンに置いた場合は、このシグニはバトルをせず、プレイヤーにダメージを与えない）
local s,id=GetID()
function s.initial_effect(c)
  -- 상대 시그니가 없어도 이 시그니만 둘 수 있다(FAQ 1). 이 시그니를 두면 배틀·데미지는 없다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local p=e:GetHandler():GetPower()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=p end,tp,0,LOCATION_SZONE,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not Duel.SelectYesNo(tp) then return end
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if h:IsLocation(LOCATION_SZONE) then g:AddCard(h) end
    if g:GetCount()>0 then Duel.SendToEna(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
