-- WXK03-003B 夢限　-Ｅ-
-- 【常】：あなたはキーを好きな枚数場に出すことができる。
-- 【自】：このルリグが《夢限　-Ｐ-》から《夢限　-Ｅ-》になったとき、あなたのルリグトラッシュからすべてのアーツをこのルリグの下に置く。
-- 【起】エクシード４：対戦相手のすべてのシグニをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  -- [の間] 【常】
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_MULTI_KEY)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTargetRange(1,0)
  c:RegisterEffect(e0)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e9:SetDescription(aux.Ability(id,1))
  e9:SetCode(EVENT_FLIPPED)
  e9:SetCondition(function(e,tp,eg,ep,ev) return ev==6379 end)
  e9:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local a=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil)
    if a:GetCount()>0 and h:IsLocation(LOCATION_LRIG) then Duel.PutUnder(h,a) end
  end)
  c:RegisterEffect(e9)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,2))
  e1:SetRange(LOCATION_LRIG)
  e1:SetExceedCost(4)
  e1:SetOperation(function(e,tp,eg)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
