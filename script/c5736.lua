-- WXDi-P13-044 聖魔姫　ハイティ//ディソナ
-- 【自】：対戦相手のアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、このシグニを場からトラッシュに置き《白》《無》《無》を支払ってもよい。そうした場合、それをトラッシュに置く。
-- 【起】《ダウン》：次の対戦相手のターン終了時まで、このシグニは「【常】：対戦相手のターンの間、【シャドウ】を得る。」を得る。
-- ライフバースト：カードを２枚引く。このターン、あなたの手札にあるシグニは《ガードアイコン》を得る。（《ガードアイコン》を持つシグニは【ガード】を得る）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local h,tc=e:GetHandler(),Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not h:IsLocation(LOCATION_SZONE) or not Duel.CanPayEna(tp,"{W}{C}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(h,REASON_EFFECT)==0 or not Duel.PayEna(tp,"{W}{C}{C}") then return end
    if tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 次の対戦相手のターン終了時まで 「【常】：対戦相手のターンの間、【シャドウ】を得る」
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_SHADOW)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
  -- 뒤에 뽑은 시그니도 가드 아이콘을 얻는다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    -- [の間] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_ICON)
    e1:SetTargetRange(LOCATION_HAND,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
