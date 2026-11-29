-- WXEX2-74 コードアンチ　ブラウン
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを４枚トラッシュに置く。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法でトラッシュに置かれた＜古代兵器＞のシグニ１枚につき－2000する。
-- 【出】：あなたのトラッシュからそれぞれレベルの異なる＜古代兵器＞のシグニ４枚を好きな順番でデッキの一番下に置く。そうした場合、【エナチャージ１】をする。
local s,id=GetID()
s.kodai=aux.ClassFilter(0,RACE_KODAIHEIKI)
function s.initial_effect(c)
  -- 덱이 모자라면 있는 만큼(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    local n=0
    if g:GetCount()>0 then
      Duel.SendToTrash(g,REASON_EFFECT)
      n=g:Filter(function(x) return s.kodai(x) and x:IsLocation(LOCATION_TRASH) end,nil):GetCount()
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc and n>0 then aux.AddPower(e,tc,-2000*n) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(s.kodai,tp,LOCATION_TRASH,0,nil)
    if g:GetCount()<4 then return end
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==0 or (sg:GetCount()==4 and aux.DistinctLevels(sg)) end)
    local sg=Duel.SelectCards(tp,g,0,4)
    if sg:GetCount()<4 then return end
    for x in Duel.SelectOrder(tp,sg):Iter() do Duel.SendToDeckBottom(x) end
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
end
