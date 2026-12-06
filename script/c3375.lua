-- WX24-P1-035 クラス・ヒストリー
-- （ピースはあなたの場にルリグが３体いないと使用できない）
-- クラス１つを宣言する。あなたのデッキの上からカードを３枚見る。その中から宣言したクラスを持つシグニを、好きな枚数公開し手札に加えて好きな枚数エナゾーンに置く。残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 클래스 선언은 고른 시그니가 함께 가진 種族로 대신한다(《クラス・リコール》 c325와 같은 근사). 본 뒤에 고르는 셈이다
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    Duel.SetSelectCheck(s.common)
    local sel=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,3)
    local hand=Group.CreateGroup()
    for x in sel:Iter() do
      if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_ENA)==0 then hand:AddCard(x) else Duel.SendToEna(x) end
    end
    if hand:GetCount()>0 then Duel.RevealCards(hand) Duel.SendToHand(hand) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
function s.common(g)
  local set
  for x in g:Iter() do
    local mine={}
    for _,k in ipairs(x:GetClasses()) do if k&0xffff~=0 then mine[k&0xffff]=true end end
    if set then for k in pairs(set) do if not mine[k] then set[k]=nil end end else set=mine end
  end
  return set==nil or next(set)~=nil
end
