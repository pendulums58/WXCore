-- WXDi-P08-065 羅石　レイ//メモリア
-- 【常】：あなたの他の、赤のシグニと＜宝石＞のシグニのパワーを＋2000する。
-- 【自】《ターン１回》：あなたの＜宝石＞のシグニ１体が対戦相手のシグニの、【出】能力か【出】能力の効果の対象になったとき、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local gem=aux.ClassFilter(0,RACE_HOUSEKI)
  -- [の間] 【常】 둘 다여도 ＋2000(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() and (x:IsColor(COLOR_RED) or gem(x)) end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 이 시그니 자신이 대상이어도(FAQ 2). 대상이 된 때 트리거(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TARGETED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if rp==tp or not re or not re:IsAbilityType(ABILITY_ON_PLAY) then return false end
    local src=re:GetHandler()
    if not (src and src:IsSigni()) then return false end
    return eg:Filter(function(x) return x:GetControler()==tp and gem(x) end,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
end
