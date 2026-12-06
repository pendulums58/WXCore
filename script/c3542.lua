-- WX24-P3-049 聖魔姫　アリオーシュ
-- 【自】：このシグニが場を離れたとき、対戦相手のルリグ１体を対象とし、《白》を支払ってもよい。そうした場合、ターン終了時まで、それは「【常】：あなたのシグニ１体を場からトラッシュに置かないかぎりアタックできない。」を得る。
-- 【自】：対戦相手のアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、このシグニを場からトラッシュに置いてもよい。そうした場合、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
local function signis(p) return Duel.GetMatchingGroup(Card.IsSigni,p,LOCATION_SIGNI,0,nil) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}")) then return end
    -- [まで] ターン終了時まで 「【常】：あなたのシグニ１体を場からトラッシュに置かないかぎりアタックできない。」:
    -- 시그니가 없으면 어택할 수 없고, 어택하면 선언할 때 1체를 트래시에
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_CANNOT_ATTACK)
    e1:SetCondition(function(e2) return signis(e2:GetHandler():GetControler()):GetCount()==0 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e1)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetCode(EFFECT_ATTACK_DECLARE)
    e2:SetOperation(function(e3)
      local p=e3:GetHandler():GetControler()
      Duel.SendToTrash(Duel.SelectCards(p,signis(p),1,1),REASON_COST)
    end)
    e2:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e2)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(h,REASON_EFFECT)
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
