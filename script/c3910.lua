-- WX25-P1-052 聖天姫　ムンカルン
-- 【自】《相手ターン》《ターン１回》：あなたの＜天使＞のシグニ１体が場を離れたとき、あなたの場に《永らえし冒険者　タウィル＝トレ》がいる場合、あなたのデッキの上からカードを３枚見る。その中からレベル２以下の＜天使＞のシグニ１枚を場に出し、残りを好きな順番でデッキの一番下に置く。そのシグニの【出】能力は発動しない。
-- 【起】《ダウン》：あなたのデッキの上からカードを３枚見る。その中から＜天使＞のシグニ１枚を場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 자신이 떠나도 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()~=tp and eg:Filter(function(x) return x:GetPreviousControler()==tp and x:IsType(TYPE_SIGNI) and x:IsClass(0,RACE_TENSHI) end,nil):GetCount()>0
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(3883) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g:Filter(function(y) return y:IsSigni() and y:IsClass(0,RACE_TENSHI) and y:GetLevel()<=2 end,nil),1,1):GetFirst()
    if x then Duel.PutOnField(x,tp,true) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_TENSHI),nil),1,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
