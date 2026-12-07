-- WX25-CP1-094 物語の起動
-- 以下の２つから１つを選ぶ。
-- ①好きな生徒１人との絆を獲得する。（カード名１つを宣言し、その【絆】能力が有効）
-- ②あなたのデッキの上からカードを５枚見る。その中から＜ブルアカ＞のシグニを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【常】：このカードはすべての領域で＜ブルアカ＞として扱う。
-- ライフバースト：どちらか１つを選ぶ。①好きな生徒１人との絆を獲得する。②あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then aux.GainBond(tp) return end
    local _,rest=aux.ExcavateToHand(tp,5,function(x) return x:IsSigni() and ba(x) end,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역(系統 없이 ＜ブルアカ＞)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_ADD_CLASS)
  e2:SetValue(aux.Class(0,RACE_BLUEARCHIVE))
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==0 then aux.GainBond(tp) return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
