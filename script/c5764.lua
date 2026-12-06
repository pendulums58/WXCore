-- WXDi-P13-075 DEEP　FREEZE
-- 対戦相手のすべてのシグニを凍結する。次の対戦相手のアップフェイズに、対戦相手が手札を１枚捨てるか《無》を支払わないかぎり、対戦相手のセンタールリグはアップしない。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    for tc in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do Duel.Freeze(tc) end
    -- [の間] 다음 상대 업 페이즈: 업하기 직전에 패 1장을 버리거나 《無》를 낼지 묻고, 하지 않으면 그 업 페이즈에 센터 루리그는 업하지 않는다.
    -- 2장 쓰면 그 수만큼 따로 묻는다(FAQ 1·2)
    local now=Duel.GetTurnCount()
    local e3=Effect.CreateEffect(e:GetHandler())
    e3:SetType(EFFECT_TYPE_FIELD)
    e3:SetCode(EFFECT_NO_UP)
    e3:SetTargetRange(0,LOCATION_LRIG)
    e3:SetValue(1)
    e3:SetCondition(function() return Duel.GetTurnPlayer()~=tp and Duel.GetTurnCount()>now end)
    e3:SetOperation(function(e4)
      local p=1-tp
      local can_dis=Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>0
      local can_pay=Duel.CanPayEna(p,"{C}")
      if not (can_dis or can_pay) or not Duel.SelectYesNo(p) then return end
      local m
      if can_dis and can_pay then m=Duel.SelectOption(p,aux.STR.DISCARD1,aux.STR.PAY_C) else m=can_dis and 0 or 1 end
      if (m==0 and aux.Discard(p,1)>0) or (m==1 and Duel.PayEna(p,"{C}")) then e4:SetLabel(1) end
    end)
    e3:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e3,tp)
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
      Duel.Down(tc,REASON_EFFECT)
      Duel.Freeze(tc)
    end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e2)
end
