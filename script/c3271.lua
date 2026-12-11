-- WX24-D1-06 ロココアド・バウンダリー
-- 対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。あなたのデッキの上からカードを４枚見る。その中から白のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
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
  -- 대상이 없어도 쓸 수 있고 뒷부분만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
    look4(tp,COLOR_WHITE)
  end)
  c:RegisterEffect(e1)
end
