-- SPDi43-01 ゆかゆか☆さんさんきらきら
-- 【自】：あなたのターン終了時、対戦相手は《無》《無》を支払わないかぎり自分のシグニ２体を選びトラッシュに置く。（１体の場合、それを選ぶ）
-- 【起】《ゲーム１回》永遠♡不滅☆宣言《白×0》：次の対戦相手のターン終了時まで、このルリグは「【常】：対戦相手のシグニの【自】能力が発動する場合、対戦相手が《無》を支払わないかぎり、その能力は何もしない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    local g=Duel.GetMatchingGroup(Card.IsSigni,o,LOCATION_SIGNI,0,nil)
    if g:GetCount()==0 then return end
    if Duel.CanPayEna(o,"{C}{C}") and Duel.SelectYesNo(o) and Duel.PayEna(o,"{C}{C}") then return end
    local n=math.min(2,g:GetCount())
    Duel.SendToTrash(Duel.SelectCards(o,g,n,n),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번). 발동 직전에 상대가 낼지 정하고, 안 내도 발동은 한 것(FAQ 1)
    local v=Effect.CreateEffect(h)
    v:SetType(EFFECT_TYPE_SINGLE)
    v:SetCode(EFFECT_ABILITY_VETO)
    v:SetLabel(1)
    v:SetEnaCost("{C}")
    v:SetRange(LOCATION_LRIG)
    v:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(v)
  end)
  c:RegisterEffect(e2)
end
