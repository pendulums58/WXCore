-- WXDi-P15-003 ひらけ！ゲート！
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたのシグニゾーン１つに【ゲート】１つを置く。
-- このゲームの間、あなたのセンタールリグは以下の能力を得る。（グロウしても新しいセンタールリグは能力を得たままである）
-- 『【起】エクシード４：【シグニバリア】１つを得る。
-- 【起】エクシード４：カードを４枚引く。』
local s,id=GetID()
function s.gate(tp)
  local zones={}
  for _,z in ipairs(Duel.GetSigniZones(tp)) do
    if not Duel.HasGate(z) then zones[#zones+1]=z end
  end
  local z=Duel.SelectZone(tp,zones)
  if z then Duel.PlaceGate(z) end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    s.gate(tp)
    local g1=Effect.CreateEffect(e:GetHandler())
    g1:SetType(EFFECT_TYPE_IGNITION)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetRange(LOCATION_LRIG)
    g1:SetExceedCost(4)
    g1:SetOperation(function(e2,tp2) Duel.GainBarrier(tp2,0,1) end)
    aux.GameCenterGrant(e,tp,g1)
    local g2=Effect.CreateEffect(e:GetHandler())
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Stringid(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetExceedCost(4)
    g2:SetOperation(function(e2,tp2) Duel.Draw(tp2,4) end)
    aux.GameCenterGrant(e,tp,g2)
  end)
  c:RegisterEffect(e1)
end
