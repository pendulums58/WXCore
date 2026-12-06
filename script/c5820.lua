-- WXDi-P14-047 コードオーダー　メル//フェゾーネ
-- 【自】：あなたのアタックフェイズ開始時、このシグニが覚醒状態の場合、【エナチャージ２】をする。
-- 【自】：このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
-- 【出】アップ状態のルリグ２体をダウンする：このシグニは覚醒する。（シグニは覚醒すると場にあるかぎり覚醒状態になる）
-- 【起】《コインアイコン》：あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():IsAwakened() end)
  e1:SetOperation(aux.EnaChargeOp(2))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:GetOwner()~=tp
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsUp,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_COST)
  end)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Awaken(h) end
  end)
  c:RegisterEffect(e3)

  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_SZONE)
  e4:SetCoinCost(1)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,3000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e4)
end
