-- WX24-P4-026 クロス・ソード
-- あなたのデッキの上からカードを５枚見る。その中からシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。この方法で手札に加えたカード１枚が白で、もう１枚が赤か青か緑か黒の場合、次の対戦相手のターン終了時まで、あなたのセンタールリグは「【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりに手札を１枚捨ててもよい。」を得る。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
-- 「１枚がcolで、もう１枚が他の色」: 여러 색이면 어느 쪽으로도 센다(FAQ 1)
local function pair(g,col)
  if g:GetCount()~=2 then return false end
  local a,b=g[1],g[2]
  local function other(x) for _,k in ipairs(COLORS) do if k~=col and x:IsColor(k) then return true end end return false end
  return (a:IsColor(col) and other(b)) or (b:IsColor(col) and other(a))
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,2)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if not pair(a:Filter(function(x) return x:IsLocation(LOCATION_HAND) end,nil),COLOR_WHITE) then return end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not lc then return end
    -- [まで] 次の対戦相手のターン終了時まで 센터 루리그가 얻는 【常】
    local e1=Effect.CreateEffect(lc)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_GUARD_COST)
    e1:SetLabel(GUARD_COST_ANY_HAND)
    e1:SetValue(1)
    e1:SetRange(LOCATION_LRIG)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    lc:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
