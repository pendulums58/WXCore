-- WX25-P2-045 アイス・フィンガーズ
-- あなたのデッキの上からカードを７枚見る。その中からスペルか＜電機＞のシグニを合計２枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。その後、この方法で手札に加えたカード１枚が青で、もう１枚が黒の場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
local s,id=GetID()
-- 2장이 각각 青·黒을 맡을 수 있는가(2색 카드는 어느 쪽이든)
local function blue_black(g)
  if g:GetCount()~=2 then return false end
  local a,b=g:GetFirst(),nil
  for x in g:Iter() do if x~=a then b=x end end
  return (a:IsColor(COLOR_BLUE) and b:IsColor(COLOR_BLACK)) or (a:IsColor(COLOR_BLACK) and b:IsColor(COLOR_BLUE))
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,7)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(function(x) return x:IsType(TYPE_SPELL) or (x:IsSigni() and x:IsClass(0,RACE_DENKI)) end,nil),0,2)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
    if not blue_black(a:Filter(function(x) return x:IsLocation(LOCATION_HAND) end,nil)) then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,-10000) end
  end)
  c:RegisterEffect(e1)
end
