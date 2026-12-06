-- WX24-P1-012 閃花繚乱　花代・参
-- 【自】：このルリグがアタックしたとき、あなたの場に＜宝石＞のシグニがある場合、《赤》《無》を支払ってもよい。そうした場合、そのアタックの間、対戦相手は【ガード】ができない。
-- 【起】《ゲーム１回》アンビション《赤×0》：カードを４枚引く。次のあなたのアタックフェイズ開始時、手札をすべて捨て、この方法で捨てたカード１枚につき【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_HOUSEKI),tp,LOCATION_SIGNI,0,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    if not (Duel.CanPayEna(tp,"{R}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{C}")) then return end
    -- [の間] 「そのアタックの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_GUARD)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_ATTACK)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,4)
    -- 이 턴의 어택 페이즈 개시 시 한 번. 덱이 모자라면 있는 만큼 에나에(FAQ 1)
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 and not done end)
    e1:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      local h=Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil)
      local n=h:GetCount()
      if n==0 then return end
      Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD)
      Duel.EnaCharge(tp2,n)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
