-- WXDi-CP01-048 コード２４３４　Ｒｕｃｏ
-- 【常】：あなたの《ダークネス・イーター》の使用コストは《無×2》減る。
-- 【自】《ターン１回》：対戦相手のシグニ１体のパワーが０以下になったとき、あなたの場にある他の＜バーチャル＞のシグニ１体につき対戦相手のデッキの上からカードを１枚トラッシュに置く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

local EATER=4548  -- 《ダークネス・イーター》
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_REDUCE_COST)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:IsCardName(EATER) end)
  e1:SetEnaCost("{C}")
  e1:SetValue(2)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_POWER_ZERO)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) return ep~=tp end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local n=Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,tp,LOCATION_SIGNI,0,nil):GetCount()
    local g=n>0 and Duel.GetDecktopGroup(1-tp,n) or nil
    if g and g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
