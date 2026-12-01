-- WXDi-P03-035 聖将姫　コウメイ
-- 【ハーモニー】緑のルリグ１体
-- 【自】：あなたの白のルリグ１体がアタックしたとき、あなたのアップ状態のシグニ２体をダウンし《白》《無》を支払ってもよい。そうした場合、そのルリグをアップし、ターン終了時まで、そのルリグは能力を失う。
-- 【自】：アップ状態のこのシグニがバニッシュされたとき、《白》《無》《無》を支払ってもよい。そうした場合、このシグニをエナゾーンからダウン状態で場に出す。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),1,function(x) return x:IsColor(COLOR_GREEN) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x:GetControler()==tp and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) and x:IsColor(COLOR_WHITE)
  end)
  e1:SetOperation(function(e,tp,eg)
    local l=eg:GetFirst()
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() end,tp,LOCATION_SZONE,0,nil)
    if g:GetCount()<2 or not Duel.CanPayEna(tp,"{W}{C}") or not Duel.SelectYesNo(tp) then return end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_COST)
    if not Duel.PayEna(tp,"{W}{C}") or not l:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    Duel.Up(l)
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    l:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  -- 코스트로 이것을 트래시에 두면 장에 돌아오지 않는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_BANISHED)
  e2:SetCondition(function(e) return e:GetHandler():IsPreviousUp() end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not Duel.CanPayEna(tp,"{W}{C}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{W}{C}{C}") then return end
    if h:IsLocation(LOCATION_ENA) then Duel.PutOnField(h,tp,false,true) end
  end)
  c:RegisterEffect(e2)
end
