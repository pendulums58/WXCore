-- WX25-P2-022 ソウイ＝スリー
-- 【自】《ターン１回》：あなたのシグニ１体がアタックしたとき、あなたの＜武勇＞のシグニ１体を対象とし、手札を１枚捨て《青》を支払ってもよい。そうした場合、ターン終了時まで、それは【アサシン（凍結状態のシグニ）】を得る。
-- 【起】《ゲーム１回》ワンサイド《青×0》：対戦相手は手札を裏向きで２つの束に分ける。あなたはどちらかの束を選び、対戦相手はその束を捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 낼지 말지는 처리 중에 정하고, 내지 않아도 이 턴은 끝(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:IsSigni() and x:GetControler()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_BUYU),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local hand=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hand:GetCount()==0 or not Duel.CanPayEna(tp,"{U}") or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)
    if not Duel.PayEna(tp,"{U}") then return end
    -- [まで] ターン終了時まで 【アサシン（凍結状態のシグニ）】(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:IsFrozen() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  -- 상대가 패를 두 묶음으로 나눈다(1장과 5장도 된다, FAQ 2): 첫째 묶음을 고르게 하고 나머지가 둘째 묶음
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local hand=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if hand:GetCount()==0 then return end
    local a=Duel.SelectCards(1-tp,hand,0,hand:GetCount())
    local b=hand:Filter(function(y) return not a:IsContains(y) end,nil)
    local pile=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 and a or b
    if pile:GetCount()>0 then Duel.SendToTrash(pile,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
end
