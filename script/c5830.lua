-- WXDi-P14-058 小罠　あや//フェゾーネ
-- 【自】：このシグニがアタックしたとき、あなたの場にレベル３の覚醒状態のシグニがある場合、カードを１枚引く。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：対戦相手のシグニ１体と、対戦相手のトラッシュからシグニ１枚を対象とし、それらのレベルが同じ場合、それらの場所を入れ替える。この方法で場に出たシグニの【出】能力は発動しない。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.lv3(tp)
  return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetLevel()==3 and x:IsAwakened() end,tp,LOCATION_SZONE,0,nil):GetCount()>0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return s.lv3(tp) end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 장의 시그니는 트래시로, 트래시의 시그니는 그 존에 새로 나온다(업 상태, FAQ 2). 라이즈 등으로 낼 수 없으면 아무 일도 없다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_TRASH,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x,y
    for t in Duel.GetTargets():Iter() do
      if t:IsLocation(LOCATION_SIGNI) then x=t elseif t:IsLocation(LOCATION_TRASH) then y=t end
    end
    if not (x and y and x:IsRelateToEffect(e) and y:IsRelateToEffect(e)) or x:GetLevel()~=y:GetLevel() or not Duel.CanPutInstead(y,x) then return end
    local z=x:GetZone()
    if Duel.SendToTrash(x,REASON_EFFECT)==0 then return end
    Duel.PutOnField(y,1-tp,true,false,true,z)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc,REASON_EFFECT)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e3)
end
