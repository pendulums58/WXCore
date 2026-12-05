-- WXDi-P11-042 幻怪姫　エクス//メモリア
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー10000以下のシグニ１体を対象とし、このシグニの下から赤のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
-- 【自】：あなたのメインフェイズ以外でこのシグニがバニッシュされたとき、このシグニの下にあったカード１枚につき対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【出】：あなたのエナゾーンからシグニを３枚までこのシグニの下に置く。
local s,id=GetID()
function s.red(x) return x:IsSigni() and x:IsColor(COLOR_RED) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=aux.BanishPowerLimit(e,10000)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=n end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=e:GetHandler():GetUnderGroup():Filter(s.red,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0 and tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  -- 바니시되기 직전에 아래에 있던 장수(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetCondition(function(e,tp) return not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN) end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local all=LOCATION_TRASH+LOCATION_ENA+LOCATION_HAND+LOCATION_MDECK+LOCATION_LDECK+LOCATION_LTRASH+LOCATION_EXCLUDE
    local n=Duel.GetMatchingGroup(function(x) return x:WasUnder(h) end,tp,all,all,nil):GetCount()
    local en=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    n=math.min(n,en:GetCount())
    if n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,en,n,n),REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not h:IsLocation(LOCATION_SZONE) then return end
    local pick=Duel.SelectCards(tp,g,0,3)
    if pick:GetCount()>0 then Duel.PutUnder(h,pick) end
  end)
  c:RegisterEffect(e3)
end
