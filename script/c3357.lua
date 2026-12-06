-- WX24-P1-014 讃型　緑姫
-- 【自】：あなたのアタックフェイズ開始時、あなたの＜地獣＞のシグニ１体を対象とし、ターン終了時まで、それのパワーを＋3000し、それは「【自】：このシグニがアタックしたとき、パワーがこのシグニのパワーの半分以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。」を得る。
-- 【起】《ゲーム１回》ワナ《緑×0》：あなたのエナゾーンからカードを３枚まで対象とし、それらを手札に加える。その後、この方法で手札に加えたカード１枚につき対戦相手のエナゾーンからカードを１枚まで対象とし、それらを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_CHIJU),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.AddPower(e,tc,3000)
    -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、パワーがこのシグニのパワーの半分以下の…バニッシュする。」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local half=e2:GetHandler():GetPower()/2
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=half end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(aux.BanishOp)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,3,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 then return end
    Duel.SendToHand(g)
    local n=g:Filter(function(x) return x:IsLocation(LOCATION_HAND) end,nil):GetCount()
    if n==0 then return end
    local o=Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,0,n,nil)
    if o:GetCount()>0 then Duel.SendToHand(o) end
  end)
  c:RegisterEffect(e2)
end
