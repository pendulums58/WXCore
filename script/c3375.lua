-- WX24-P1-035 クラス・ヒストリー
-- （ピースはあなたの場にルリグが３体いないと使用できない）
-- クラス１つを宣言する。あなたのデッキの上からカードを３枚見る。その中から宣言したクラスを持つシグニを、好きな枚数公開し手札に加えて好きな枚数エナゾーンに置く。残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 種族를 선언한 뒤 본다(＜天使＞면 ＜精像：天使＞·＜奏像：天使＞ 모두, 용어집: クラス)
  e1:SetOperation(function(e,tp)
    local cls=Duel.AnnounceClass(tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sel=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsClass(cls>>16,cls&0xffff) end,nil),0,3)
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
