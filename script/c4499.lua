-- WXDi-CP01-020 【アシスト】月ノ美兎　レベル１【罪】
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから《ガードアイコン》を持たない、共通するクラスを持つシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
local function share_class(a,b)
  for _,ca in ipairs(a:GetClasses()) do
    for _,cb in ipairs(b:GetClasses()) do if ca==cb then return true end end
  end
  return false
end
function s.initial_effect(c)
  -- 2장을 대상으로 못 하면 1장도 넣지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    local cand=function(x) return x:IsSigni() and not x:HasGuardIcon() end
    local pool=Duel.GetMatchingGroup(cand,tp,LOCATION_TRASH,0,nil)
    local ok=pool:Filter(function(x) return pool:Filter(function(y) return y~=x and share_class(x,y) end,nil):GetCount()>0 end,nil)
    if ok:GetCount()<2 then return end
    local a=Duel.SelectTarget(tp,function(x) return ok:IsContains(x) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    local b=Duel.SelectTarget(tp,function(x) return x~=a and cand(x) and share_class(a,x) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if a and b then
      local sg=Group.CreateGroup()
      sg:AddCard(a) sg:AddCard(b)
      Duel.SendToHand(sg)
    end
  end)
  c:RegisterEffect(e1)
end
