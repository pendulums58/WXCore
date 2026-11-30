-- WXDi-P01-042 幻獣神　オサギツネ
-- 【自】：このシグニがアタックしたとき、このターンにあなたのデッキからカードが１枚以上エナゾーンに移動していた場合、対戦相手のパワー12000以上のシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【出】：他のシグニを２体まで対象とし、ターン終了時まで、それらのパワーを＋5000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 【エナチャージ】도 덱에서 에나로 옮긴 것(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return s.fromdeck(tp) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=12000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{G}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{G}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  -- 상대 시그니도 대상으로 할 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,0,2,e:GetHandler())
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then aux.AddPower(e,x,5000) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e2)
end
-- 이 턴에 내 에나에 놓인 카드 중 덱에서 온 것이 있는가. 근사: 그 뒤 에나에서 다시 옮겨진 카드는 어디서 왔는지 모른다
function s.fromdeck(tp)
  return Duel.GetEnaPlacedThisTurn(tp):Filter(function(x) return x:IsPreviousLocation(LOCATION_MDECK) end,nil):GetCount()>0
end
