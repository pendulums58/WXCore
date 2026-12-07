-- WX25-P1-089 コードイート　リンゴアメ
-- 【自】：このシグニがアタックしたとき、このシグニの下にあるシグニ１枚を対象とし、あなたのエナゾーンにそれと共通するクラスを持つシグニがない場合、それをエナゾーンに置く。
-- 【出】：あなたのデッキの一番上のカードをこのシグニの下に置く。
local s,id=GetID()
local function share(a,b)
  for _,k in ipairs(a:GetClasses()) do for _,k2 in ipairs(b:GetClasses()) do if k==k2 then return true end end end
  return false
end
function s.initial_effect(c)
  local k1=Effect.CreateEffect(c)
  k1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  k1:SetDescription(aux.Ability(id,0))
  k1:SetCode(EVENT_ATTACK)
  k1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local x=Duel.SelectTarget(tp,function(y) return h:GetUnderGroup():IsContains(y) and y:IsType(TYPE_SIGNI) end,tp,LOCATION_UNDER,0,1,1,nil):GetFirst()
    if not x then return end
    if Duel.GetMatchingGroup(function(y) return y:IsSigni() and share(x,y) end,tp,LOCATION_ENA,0,nil):GetCount()==0 then Duel.SendToEna(x) end
  end)
  c:RegisterEffect(k1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetDecktopGroup(tp,1)
    if h:IsLocation(LOCATION_SIGNI) and g:GetCount()>0 then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e2)
end
