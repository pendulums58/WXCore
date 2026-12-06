-- WXEX2-06 ドーナ　ＦＯＵＲＴＨ＋＋＋
-- 【自】：各アタックフェイズ開始時、シグニ１体を対象とし、ターン終了時まで、それはクラスを失い、＜怪異＞を得る。
-- 【自】：＜怪異＞のシグニ１体がアタックしたとき、あなたのトラッシュからそのシグニと同じレベルの無色ではないシグニ１枚を対象とし、それを手札に加える。
-- 【起】エスケープ《コインアイコン》：次の対戦相手のターン終了時まで、あなたは対戦相手のルリグによってダメージを受けず、あなたの手札とエナゾーンにあるカードは対戦相手の効果によってデッキとトラッシュに移動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- 【自】 어느 쪽 시그니든(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SET_CLASS)
    e1:SetValue(aux.Class(SYS_SEISEI,RACE_KAII))
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  -- 【自】 상대 ＜怪異＞의 어택이어도(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:IsSigni() and x:IsClass(0,RACE_KAII) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lv=eg:GetFirst():GetLevel()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv and x:GetColor()~=0 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetProperty(EFFECT_FLAG_COIN_TECH)  -- コイン技「エスケープ」
  e3:SetRange(LOCATION_LRIG)
  e3:SetCoinCost(1)
  e3:SetOperation(function(e,tp)
    -- [まで] 次の対戦相手のターン終了時まで
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetValue(aux.DAMAGE.OPP_LRIG_ATTACK)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e1,tp)
    -- 패·에나 존의 카드는 상대 효과로 덱·트래시에 가지 않는다
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_NO_MOVE)
    e2:SetTargetRange(LOCATION_HAND+LOCATION_ENA,0)
    e2:SetValue(function(ef,x,to_loc,reason,rp) return reason&REASON_EFFECT~=0 and rp~=tp and to_loc&(LOCATION_MDECK+LOCATION_TRASH)~=0 end)
    e2:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e3)
end
