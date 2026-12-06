-- WX24-P1-011 月日の巫女　タマヨリヒメ
-- 【自】：このルリグがアタックしたとき、あなたの場に＜アーム＞のシグニがある場合、手札を１枚捨て《白》を支払ってもよい。そうした場合、このルリグをアップし、ターン終了時まで、このルリグは能力を失う。
-- 【起】《ゲーム１回》ホープ《白×0》：このターン、次にあなたのシグニ１体がバトルによってシグニ１体をバニッシュしたとき、そのあなたのシグニをアップし、ターン終了時まで、そのシグニは能力を失う。
local s,id=GetID()
-- [まで] ターン終了時まで 능력을 잃는다
local function lose(e,x)
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_LOSE_ABILITY)
  e1:SetReset(RESET_PHASE+PHASE_END)
  x:RegisterEffect(e1)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_ARM),tp,LOCATION_SIGNI,0,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.CanPayEna(tp,"{W}") or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)
    if not Duel.PayEna(tp,"{W}") or not h:IsLocation(LOCATION_LRIG) then return end
    Duel.Up(h)
    lose(e,h)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」 한 번. 【シュート】로 트래시에 가도 바니시는 한 것(FAQ 1)
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_BANISHED)
    e1:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
      local b=Duel.GetBanisher()
      return not done and r&REASON_BATTLE~=0 and b and b:IsSigni() and b:GetControler()==tp2
    end)
    e1:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      local b=Duel.GetBanisher()
      if not (b and b:IsLocation(LOCATION_SIGNI)) then return end
      Duel.Up(b)
      lose(e,b)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
