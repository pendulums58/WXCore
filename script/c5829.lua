-- WXDi-P14-057 熱気の開眼
-- あなたの赤のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【自】《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。」を得る。それが《羅輝石　花代//フェゾーネ》の場合、それは覚醒する。（シグニは覚醒すると場にあるかぎり覚醒状態になる）
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 다음 상대 턴 종료 시까지 「【自】《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき…」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_TARGETED)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp) return rp==1-e2:GetHandlerPlayer() end)
    g:SetOperation(function(e2,tp2)
      local ena=Duel.GetMatchingGroup(nil,1-tp2,LOCATION_ENA,0,nil)
      if ena:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp2,ena,1,1),REASON_EFFECT) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    tc:GrantEffect(g)
    if tc:IsCardName(5816) then Duel.Awaken(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
