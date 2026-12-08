-- WX26-P1-040 マジカル・バブル
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。あなたのデッキの上からカードを５枚見る。その中から＜トリック＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。あなたの手札からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-8000) end
    local _,rest=aux.ExcavateToHand(tp,5,aux.ClassFilter(0,RACE_TRICK),0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then
      local x=Duel.SelectCards(tp,hg,0,1):GetFirst()
      if x then Duel.SetMagicBox(x,tp) end
    end
  end)
  c:RegisterEffect(e1)
end
