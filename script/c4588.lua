-- WXDi-CP02-041 奥空アヤネ(水着)
-- 【出】：クラフトの《雨雲号》１つを場に出す。
-- 【絆出】：【エナチャージ１】をする。その後、あなたのエナゾーンから＜ブルアカ＞のカードを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local AMAGUMO=4642
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=Duel.AddCraft(AMAGUMO,tp)
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 then Duel.SendToHand(Duel.SelectCards(tp,g,0,1)) end
  end)
  c:RegisterEffect(e2)
end
