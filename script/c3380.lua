-- WX24-P1-040 聖英姫　キュリー
-- 【自】：あなたのアタックフェイズ開始時、あなたのアップ状態のルリグ１体をダウンしてもよい。その後、この方法でダウンしたルリグと同じレベルの対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それを手札に戻す。
-- 【自】：あなたのアタックフェイズ開始時、あなたのアップ状態のルリグ１体をダウンしてもよい。次の対戦相手のターン終了時まで、このシグニは【シャドウ（この方法でダウンしたルリグと同じレベルのシグニ）】を得る。
local s,id=GetID()
-- 「アップ状態のルリグ１体をダウンしてもよい」: 다운한 루리그(안 했으면 nil)
local function down_lrig(tp)
  local g=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
  local l=Duel.SelectCards(tp,g,0,1):GetFirst()
  if l then Duel.Down(l) end
  return l
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local l=down_lrig(tp)
    if not l then return end
    local lv=l:GetLevel()
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local l=down_lrig(tp)
    local h=e:GetHandler()
    if not l or not h:IsLocation(LOCATION_SIGNI) then return end
    local lv=l:GetLevel()
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetLevel()==lv end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
