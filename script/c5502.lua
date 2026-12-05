-- WXDi-P09-069 LIVELY　LIVE
-- あなたの《羅菌姫　みこみこ//メモリア》か《中罠　ゆかゆか//メモリア》か《羅原　まほまほ//メモリア》か青のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【自】《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき、対戦相手の手札を１枚見ないで選び、捨てさせる。」を得る。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsColor(COLOR_BLUE) or x:IsCardName(4830) or x:IsCardName(5488) or x:IsCardName(736)) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで. 바니시·능력을 잃는 효과의 대상이 돼도 트리거한 것은 발동한다(FAQ 1)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_TARGETED)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp) return rp~=tp2 end)
    g:SetOperation(function(e2,tp2)
      local h=Duel.GetMatchingGroup(nil,tp2,0,LOCATION_HAND,nil)
      if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp2,h,1,1),REASON_EFFECT+REASON_DISCARD) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e2)
end
