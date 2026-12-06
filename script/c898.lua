-- WXDi-P16-077 翠魔　バン//フェゾーネ
-- 【起】《緑》《緑》このシグニを場からトラッシュに置く：対戦相手は自分のパワー10000以上のシグニ１体を選びエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상을 고르지 않아 【シャドウ】도 고를 수 있다. 바니시가 아니다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("{G}{G}")
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SendToTrash(e:GetHandler(),REASON_COST)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()>=10000 end,1-tp,LOCATION_SZONE,0,nil)
    if g:GetCount()>0 then Duel.SendToEna(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
