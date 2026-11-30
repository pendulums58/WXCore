-- SP10-003 幻竜姫　スヴァローグ
-- 【常】：あなたのエナゾーンに白か青か緑か黒のカードがあるかぎり、このシグニのパワーは＋2000される。
-- 【自】：対戦相手のエナゾーンにカード１枚が置かれたとき、そこに８枚以上のカードがある場合、あなたはそこから対象のカード１枚をトラッシュに置く。
-- 【自】：このシグニがアタックしたとき、パワー12000以下のシグニ１体を対象とし、あなたと対戦相手のエナゾーンにあるカードの合計が７枚以下の場合、それをバニッシュする。
-- ライフバースト：対戦相手のエナゾーンから、カード１枚と【マルチエナ】を持つカード１枚を対象とし、それらをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 여러 색이 있어도 ＋2000까지. 【マルチエナ】의 무색 카드는 아니다(FAQ 2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:GetColor()&(COLOR_WHITE|COLOR_BLUE|COLOR_GREEN|COLOR_BLACK)~=0 end,e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>0
  end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 1장마다 트리거하고, 처리할 때마다 8장 이상인지 본다(FAQ 5). 같이 바니시돼도 트리거(FAQ 4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_ENA)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg) for x in eg:Iter() do if x:GetControler()~=tp then return true end end return false end)
  e2:SetOperation(function(e,tp,eg)
    local n=0
    for x in eg:Iter() do if x:GetControler()~=tp then n=n+1 end end
    for _=1,n do
      if Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()<8 then break end
      local tc=Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
      if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e2)
  -- 조건과 관계없이 대상은 고른다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ATTACK)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,LOCATION_ENA,nil):GetCount()<=7 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
  -- 【マルチエナ】가 없어도 1장, 1장뿐이어도 그것을(FAQ 10)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local a=Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
    Duel.SelectTarget(tp,function(x) return x~=a and x:HasKeyword(EFFECT_MULTI_ENA) end,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e4)
end
