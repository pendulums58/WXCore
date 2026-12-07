-- WX25-P1-030 冒険の鍵主　ウムル＝トレ
-- 【起】《ターン１回》《黒》：対戦相手のシグニ１体を対象とし、あなたのトラッシュからそれぞれレベルの異なる＜古代兵器＞のシグニ３枚を好きな順番でデッキの一番下に置く。そうした場合、それをバニッシュする。
-- 【起】《ゲーム１回》プライマル　シグニを３体まで場からトラッシュに置く：あなたのトラッシュからこの方法でトラッシュに置いたシグニ１体につきシグニ１枚を対象とし、それらを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 《黒》로 낸 카드도 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetEnaCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KODAIHEIKI),tp,LOCATION_TRASH,0,nil)
    local lv={}
    for x in g:Iter() do lv[x:GetLevel()]=true end
    local n=0
    for _ in pairs(lv) do n=n+1 end
    if n<3 then return end
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==3 and aux.DistinctLevels(sg) end)
    local sg=Duel.SelectCards(tp,g,3,3)
    if sg:GetCount()<3 then return end
    Duel.SendToDeckBottom(Duel.SelectOrder(tp,sg),false)
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
    if chk==0 then return true end
    e:SetLabel(Duel.SendToTrash(Duel.SelectCards(tp,g,0,math.min(3,g:GetCount())),REASON_COST))
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=e:GetLabel()
    if n>0 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,n,n,nil) end
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end end
  end)
  c:RegisterEffect(e2)
end
