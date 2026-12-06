-- WXDi-P15-090 羅原　Kｒ
-- 【自】《ターン１回》：対戦相手のターンの間、あなたの＜原子＞のシグニ１体がバニッシュされたとき、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 자신이 바니시되어도 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetRange(LOCATION_SZONE+LOCATION_ENA+LOCATION_TRASH)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    if Duel.GetTurnPlayer()==tp then return false end
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SZONE) or eg:IsContains(h)) then return false end
    return eg:Filter(function(x) return x:GetOwner()==tp and x:IsClass(0,RACE_GENSHI) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
end
