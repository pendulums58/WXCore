-- WXEX2-79 羅菌　オタフク
-- 【出】：対戦相手の中央のシグニゾーンに【ウィルス】１つを置く。
-- 【起】《ターン１回》《黒》：対戦相手の感染状態のシグニ１体を対象とし、あなたの他の＜微菌＞のシグニ１体をバニッシュする。そうした場合、ターン終了時まで、それのパワーをこの方法でバニッシュしたシグニのパワーと同じだけ－（マイナス）する。
local s,id=GetID()
function s.initial_effect(c)
  -- 이미 있으면 아무 일 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local z=Duel.GetSigniZones(1-tp)[2]
    if z then Duel.PlaceVirus(z) end
  end)
  c:RegisterEffect(e1)
  -- 감염이 풀려도 －는 남는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsInfected() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_BIKIN),tp,LOCATION_SZONE,0,e:GetHandler()),1,1):GetFirst()
    if not x then return end
    local pw=x:GetPower()
    if Duel.Banish(x)==0 then return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and pw>0 then aux.AddPower(e,tc,-pw) end
  end)
  c:RegisterEffect(e2)
end
