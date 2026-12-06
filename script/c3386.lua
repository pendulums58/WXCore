-- WX24-P1-046 幻獣神　オサコ
-- 【自】《ターン１回》：あなたの他の＜地獣＞のシグニ１体が場に出たとき、【エナチャージ１】をする。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《讃型　緑姫》がいる場合、あなたのトラッシュから＜地獣＞のシグニ１枚を対象とし、それをデッキの一番下に置いてもよい。その後、あなたの＜地獣＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーをこの方法でデッキに移動したシグニのパワーと同じだけ＋（プラス）する。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니와 같이 나와도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local h=e:GetHandler()
    return eg:Filter(function(x) return x~=h and x:IsSigni() and x:GetControler()==tp and x:IsClass(0,RACE_CHIJU) end,nil):GetCount()>0
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3357) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_CHIJU),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(x,false)
    if not x:IsLocation(LOCATION_MDECK) then return end
    local p=x:GetPower()
    local tc=Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_CHIJU),tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if not tc then return end
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(p)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
end
