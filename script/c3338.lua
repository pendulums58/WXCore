-- WXDi-P02-086 凶魔　アガレス
-- 【起】《ターン１回》デッキの上からカードを２枚トラッシュに置く：ターン終了時まで、このシグニのパワーを＋2000する。
-- ライフバースト：あなたのトラッシュから黒のシグニ１枚を対象とし、それを手札に加える。対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱이 1장이면 코스트를 낼 수 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetDecktopGroup(tp,2)
    if chk==0 then return g:GetCount()>=2 end
    Duel.SendToTrash(g,REASON_COST)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,2000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  -- 한쪽을 못 해도 다른 쪽은 한다(FAQ 2)
  local a,b=nil,nil
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    a=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    b=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
  end)
  e2:SetOperation(function(e,tp)
    if a and a:IsRelateToEffect(e) then Duel.SendToHand(a) end
    if b and b:IsRelateToEffect(e) then aux.AddPower(e,b,-3000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
