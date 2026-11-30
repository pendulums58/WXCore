-- WXDi-P00-021 アト＝リマインド
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【出】：あなたの場にあるいずれかのシグニと共通するクラスを持つ対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。そうした場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  -- 클래스는 왼쪽·오른쪽을 합쳐 하나(FAQ 2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local mine=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil)
    Duel.SelectTarget(tp,function(x)
      if not x:IsSigni() then return false end
      for m in mine:Iter() do if aux.ShareClass(Group.CreateGroup(x,m)) then return true end end
      return false
    end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 놓지 못했으면 에나 차지도 없다(FAQ 1)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.SendToEna(tc)>0 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
end
