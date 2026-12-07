-- WXDi-P11-040 大罠　パントマイム
-- 【常】《相手ターン》：対戦相手は、能力か効果で対象を選ぶ際、可能ならばこのシグニを対象とする。
-- 【自】《相手ターン》《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき、あなたの他のシグニ１体を対象とし、ターン終了時まで、それは【シャドウ】を得る。
-- ライフバースト：カードを１枚引く。その後、あなたのライフクロス１枚を手札に加えてもよい。そうした場合、あなたの手札を１枚ライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 2체를 고르면 하나는 이 시그니, 【シャドウ】면 다른 시그니(FAQ 1·4·5·6)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MUST_TARGET)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(1)  -- 시그니가 아닌 능력·효과도
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TARGETED)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return rp~=tp and Duel.GetTurnPlayer()~=tp and e:GetHandler():IsLocation(LOCATION_SZONE)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_SHADOW) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  -- 라이프는 맨 위부터, 패의 카드는 맨 위에(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local top=Duel.GetLifetopGroup(tp,1)
    if top:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToHand(top)==0 then return end
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()>0 then Duel.SendToLife(Duel.SelectCards(tp,h,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
