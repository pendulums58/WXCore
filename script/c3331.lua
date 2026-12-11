-- WX24-D5-06 モーメンタリー・パニッシュ
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。あなたのデッキの上からカードを４枚見る。その中から黒のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local function look4(tp,col)
  local g=Duel.GetDecktopGroup(tp,4)
  if g:GetCount()==0 then return end
  Duel.ConfirmCards(tp,g)
  local a=Duel.SelectCards(tp,g:Filter(function(x) return x:IsColor(col) end,nil),0,2)
  if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
  local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
end
function s.initial_effect(c)
  -- 대상이 없어도 뒷부분은 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
    look4(tp,COLOR_BLACK)
  end)
  c:RegisterEffect(e1)
end
