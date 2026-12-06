-- WX24-P3-008 今昔之感
-- このアーツを使用する際、手札からパワー10000以上のシグニを３枚まで捨てる。このアーツの使用コストはこの方法で捨てたシグニ１枚につき《緑×1》減る。
-- 《リコレクトアイコン》［４枚以上］このターン、対戦相手のシグニ１体がアタックしたとき、そのアタックを無効にする。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function bigs(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,LOCATION_HAND,0,nil) end
function s.initial_effect(c)
  local sel=nil
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetMinCost(function(e,tp,base) return Duel.ReduceCost(base,"{G}",math.min(3,bigs(tp):GetCount())) end)
  e1:SetDeclare(function(e,tp)
    local base,g=Duel.GetUseCost(),bigs(tp)
    local hi=math.min(3,g:GetCount())
    local lo=0
    while lo<hi and not Duel.CanPayEna(tp,Duel.ReduceCost(base,"{G}",lo)) do lo=lo+1 end
    sel=Duel.SelectCards(tp,g,lo,hi)
    Duel.SetUseCost(Duel.ReduceCost(base,"{G}",sel:GetCount()))
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if sel and sel:GetCount()>0 then Duel.SendToTrash(sel,REASON_COST+REASON_DISCARD) end
  end)
  -- 어택할 때마다 무효(FAQ 2)
  e1:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x and x:GetControler()~=tp2 and x:IsSigni() end)
    e1:SetOperation(function() Duel.NegateAttack() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
