-- WX26-P1-062 幻竜姫　シンリュウ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①あなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニ１枚を対象とし、それをエナゾーンに置く。
-- ②あなたのエナゾーンにあるカードの枚数が対戦相手より多い場合、対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      local cl=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
      local col=cl and cl:GetColor() or 0
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:GetColor()&col)~=0 end,tp,LOCATION_TRASH,0,1,1,nil)
    elseif Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()>Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil):GetCount() then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if e:GetLabel()==0 then
      if tc and tc:IsLocation(LOCATION_TRASH) then Duel.SendToEna(tc,REASON_EFFECT) end
    else
      if tc and tc:IsLocation(LOCATION_SZONE) and Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()>Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil):GetCount() then
        Duel.Banish(tc,REASON_EFFECT)
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
