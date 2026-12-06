-- WXK11-032 小装　エナジェ
-- 【常】：対戦相手のシグニがこのシグニによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- 【起】手札を１枚捨てる：ターン終了時まで、このシグニのパワーを＋6000する。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 바니시는 그대로라 「バニッシュされたとき」는 발동한다. 「効果を受けない」 시그니도 트래시로(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetValue(aux.REDIRECT.KILL_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.DiscardCost(1))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,6000) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e3)
end
