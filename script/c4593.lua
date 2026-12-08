-- WXDi-CP02-046 火宮チナツ
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから《ガードアイコン》を持たない、共通するクラスを持つシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
local function share_class(a,b)
  for _,ca in ipairs(a:GetClasses()) do
    for _,cb in ipairs(b:GetClasses()) do if ca==cb then return true end end
  end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local m=Duel.GetDecktopGroup(tp,2)
    if m:GetCount()>0 then Duel.SendToTrash(m,REASON_EFFECT) end
    local pool=Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,nil)
    local valid=pool:Filter(function(a)
      return pool:Filter(function(b) return b~=a and share_class(a,b) end,nil):GetCount()>0
    end,nil)
    if valid:GetCount()<2 then return end
    local c1=Duel.SelectCards(tp,valid,1,1):GetFirst()
    if not c1 then return end
    local c2=Duel.SelectCards(tp,pool:Filter(function(b) return b~=c1 and share_class(c1,b) end,nil),1,1):GetFirst()
    if not c2 then return end
    local sg=Group.CreateGroup()
    sg:AddCard(c1) sg:AddCard(c2)
    Duel.SendToHand(sg)
  end)
  c:RegisterEffect(e1)
end
