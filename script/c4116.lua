-- WX25-P3-047 以火龍火
-- あなたのデッキの上からカードを７枚見る。その中から＜龍獣＞のシグニを２枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。その後、この方法で手札に加えたカード１枚が赤で、もう１枚が緑の場合、対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
-- 2장이 각각 赤·緑을 맡을 수 있는가(2색 카드는 어느 쪽이든)
local function red_green(g)
  if g:GetCount()~=2 then return false end
  local a,b=g:GetFirst(),nil
  for x in g:Iter() do if x~=a then b=x end end
  return (a:IsColor(COLOR_RED) and b:IsColor(COLOR_GREEN)) or (a:IsColor(COLOR_GREEN) and b:IsColor(COLOR_RED))
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,7)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_RYUJU),nil),0,2)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
    if not red_green(a:Filter(function(x) return x:IsLocation(LOCATION_HAND) end,nil)) then return end
    local m=aux.BanishPowerLimit(e,12000)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
