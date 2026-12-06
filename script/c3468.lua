-- WX24-P2-054 羅植姫　ジャックビーンズ
-- 【自】《相手ターン》《ターン１回》：あなたのレベル２以上の＜植物＞のシグニ１体が場を離れたとき、あなたのエナゾーンからレベル１の＜植物＞のシグニを１枚まで対象とし、それを場に出す。それの【出】能力は発動しない。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《参式　一衣》がいる場合、対戦相手のシグニを３体まで対象とし、それらのレベルの合計１につき《緑》を支払ってもよい。そうした場合、それらをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.GetTurnPlayer()~=tp and x and x:IsSigni() and x:GetPreviousControler()==tp and x:IsClass(0,RACE_SHOKUBUTSU) and x:GetLevel()>=2
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_SHOKUBUTSU) and x:GetLevel()==1 end,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp,true) end
  end)
  c:RegisterEffect(e1)
  -- 에나에 두기는 바니시가 아니다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3445) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,3,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 then return end
    local n=0
    for x in g:Iter() do n=n+x:GetLevel() end
    local cost=string.rep("{G}",n)
    if n>0 and not (Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost)) then return end
    Duel.SendToEna(g)
  end)
  c:RegisterEffect(e2)
end
