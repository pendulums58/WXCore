-- WX25-CP1-035 物語の幕開け
-- あなたのデッキの上からカードを４枚見る。その中から＜ブルアカ＞のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。好きな生徒１人との絆を獲得する。（カード名１つを宣言する。宣言されたカード名のカードの【絆】能力が有効になる）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,4,ba,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    aux.GainBond(tp)
  end)
  c:RegisterEffect(e1)
end
