-- WXEX2-31 獅子の栄光　ヘラクレース
-- 【自】：あなたの他のシグニ１体が対戦相手の効果によって場を離れたとき、このシグニを場からトラッシュに置いてもよい。そうした場合、あなたのデッキから対戦相手の効果によって場を離れたそのシグニと同じ名前のシグニ１枚を探して場に出し、デッキをシャッフルする。それの【出】能力は発動しない。
-- 【出】《白》：このシグニをチアガールにする。
-- 【起】《ダウン》：対戦相手のシグニ１体を対象とし、あなたのトラッシュからそれぞれレベルの異なる＜天使＞のシグニ４枚をデッキに加えてシャッフルする。そうした場合、それを手札に戻す。
local s,id=GetID()
s.tenshi=aux.ClassFilter(0,RACE_TENSHI)
function s.initial_effect(c)
  -- 같이 떠났으면 트래시에 둘 수 없다(FAQ 3). 어느 빈 존이든(FAQ 4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return r&REASON_EFFECT~=0 and rp==1-tp and e:GetHandler():IsLocation(LOCATION_SZONE)
      and eg:Filter(function(x) return x:IsSigni() and x:GetOwner()==tp and x~=e:GetHandler() end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg)
    local h=e:GetHandler()
    local left=eg:Filter(function(x) return x:IsSigni() and x:GetOwner()==tp and x~=h end,nil):GetFirst()
    if not left or not h:IsLocation(LOCATION_SZONE) or Duel.SendToTrash(h,REASON_EFFECT)==0 then return end
    local y=aux.Search(tp,function(w) return w:IsSigni() and w:IsSameName(left) end,1):GetFirst()
    if y then Duel.PutOnField(y,tp,true) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
  -- 대상이 없어도 덱에 넣을 수 있다(FAQ 1). 4장이 아니면 넣지 않는다(FAQ 5)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(aux.SelfDownCost)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(s.tenshi,tp,LOCATION_TRASH,0,nil)
    local lv={}
    local n=0
    for x in g:Iter() do if not lv[x:GetLevel()] then lv[x:GetLevel()]=true n=n+1 end end
    if n<4 then return end
    Duel.SetSelectCheck(aux.DistinctLevels)
    local sg=Duel.SelectCards(tp,g,4,4)
    if sg:GetCount()<4 then return end
    Duel.SendToDeckShuffle(sg,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
