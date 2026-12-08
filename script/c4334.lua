-- WX26-P1-072 コードイート　シュークリーム
-- 【常】《相手ターン》：このシグニの下にカードがあるかぎり、このシグニのパワーは＋4000される。
-- 【出】エナゾーンから＜調理＞のシグニ１枚をこのシグニの下に置く：ターン終了時まで、この方法で下に置いたシグニと同じレベルの対戦相手のすべてのシグニは能力を失う。
-- ライフバースト：どちらか１つを選ぶ。①ターン終了時まで、対戦相手のすべてのシグニは能力を失う。②カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 相手ターン、このシグニの下にカードがあるかぎり、パワー＋4000
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return (Duel.GetTurnPlayer()~=e:GetHandlerPlayer()) and e:GetHandler():GetUnderGroup():GetCount()>0 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_CHOURI) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return eg:GetCount()>0 end
    local tc=Duel.SelectCards(tp,eg,1,1):GetFirst()
    if not tc then return false end
    local lv=tc:GetLevel()
    Duel.PutUnder(e:GetHandler(),tc)
    if tc:IsLocation(LOCATION_UNDER) then
      e:SetLabel(lv)
      return true
    end
    return false
  end)
  e2:SetOperation(function(e,tp)
    local lv=e:GetLabel()
    local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,nil)
    for tc in og:Iter() do aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)))
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil)
      for tc in og:Iter() do aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
    else Duel.Draw(tp,2) end
  end)
  c:RegisterEffect(lb)
end
