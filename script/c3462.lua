-- WX24-P2-047 聖天姫　アダム
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《満月の使徒　小湊るう子》がいる場合、《白》を支払ってもよい。そうした場合、以下の２つから１つを選ぶ。
-- ①このターン、対戦相手は追加で《無》《無》を支払わないかぎり【ガード】ができない。
-- ②対戦相手のルリグ１体を対象とし、次の対戦相手のターン終了時まで、それは「【常】：《無》《無》を支払わないかぎりアタックできない。」を得る。
-- 【起】《ダウン》：あなたの場に＜悪魔＞のシグニがある場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 2체면 겹친다(FAQ 3). 가드·어택마다 낸다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3436) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if not (Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}")) then return end
    local h=e:GetHandler()
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      -- [の間] 「このターン」
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_GUARD_COST)
      e1:SetLabel(GUARD_COST_ENA)
      e1:SetValue(2)
      e1:SetTargetRange(0,1)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
      return
    end
    -- 그로우하면 이어받지 않는다(FAQ 4). 능력을 잃으면 같이 잃는다(FAQ 2)
    local tc=Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst()
    if not tc then return end
    -- [まで] 次の対戦相手のターン終了時まで 「【常】：《無》《無》を支払わないかぎりアタックできない。」
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetCode(EFFECT_ATTACK_COST)
    e2:SetEnaCost("{C}{C}")
    e2:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(e2)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_AKUMA),tp,LOCATION_SIGNI,0,nil):GetCount()>0 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
end
