-- WXDi-CP02-087 水羽ミモリ
-- 【出】：あなたのエナゾーンに＜ブルアカ＞のカードが５枚以上ある場合、あなたのエナゾーンから＜ブルアカ＞のシグニを１枚まで対象とし、それを場に出す。
-- 【絆常】：【シャドウ（パワー8000以下のシグニ）】
-- ライフバースト：【エナチャージ２】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil):GetCount()>=5 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】 【シャドウ（パワー8000以下のシグニ）】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(function(e,from) return from:IsSigni() and from:GetPower()<=8000 end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,2)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,nil)
    if g:GetCount()>0 then Duel.SendToHand(Duel.SelectCards(tp,g,0,1)) end
  end)
  c:RegisterEffect(lb)
end
