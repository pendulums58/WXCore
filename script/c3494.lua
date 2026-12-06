-- WX24-P2-087 葉刃
-- あなたの＜植物＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】：あなたのアタックフェイズ開始時、パワーがこのシグニのパワー以下の対戦相手のシグニ１体を対象とし、アップ状態のこのシグニをダウンしてもよい。そうした場合、それをエナゾーンに置く。」を得る。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_SHOKUBUTSU),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  -- 에나에 두기는 바니시가 아니다(FAQ 1)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで 「【自】：あなたのアタックフェイズ開始時、…それをエナゾーンに置く。」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    g:SetRange(LOCATION_SIGNI)
    g:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local p=e2:GetHandler():GetPower()
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=p end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(function(e2,tp2)
      local x,h=Duel.GetFirstTarget(),e2:GetHandler()
      if not (x and x:IsRelateToEffect(e2)) or not (h:IsLocation(LOCATION_SIGNI) and h:IsUp()) or not Duel.SelectYesNo(tp2) then return end
      Duel.Down(h)
      Duel.SendToEna(x)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
end
