-- WXDi-D02-24 コード２４３４　樋口楓
-- 【常】：あなたの中央のシグニゾーンにある＜バーチャル＞のシグニのパワーを＋3000する。
-- 【自】：このシグニがバニッシュされたとき、ターン終了時まで、あなたのすべての＜バーチャル＞のシグニのパワーを＋３０００する。
-- ライフバースト：あなたのトラッシュから＜バーチャル＞のシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 자신이 중앙에 있어도 받는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return x:IsClass(0,RACE_VIRTUAL) and x:IsInZone("signi_center") end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  -- 그때 장에 있던 시그니만. 나중에 나온 것은 아니다(FAQ 2)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_VIRTUAL),tp,LOCATION_SIGNI,0,nil):Iter() do
      aux.AddPower(e,x,3000)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_VIRTUAL),tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e3)
end
