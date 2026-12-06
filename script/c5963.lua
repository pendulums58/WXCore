-- WXDi-P16-007 ブラック・サプライズ
-- 【使用条件】あなたの場に黒のルリグがいる
-- あなたの場に黒のルリグが２体以上いるかぎり、このピースの使用コストはあなたの場にいる黒のルリグ１体につき《黒×1》減る。
-- このターン、あなたの効果によって対戦相手のシグニのパワーが－（マイナス）される場合、代わりに２倍－（マイナス）される。
-- このターン、対戦相手のシグニがバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
local s,id=GetID()
function s.n(tp) return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.n(tp)>0 end)
  -- [の間] 2체 이상일 때 1체당 《B》 하나씩 줄인다(없는 기호는 그대로)
  aux.SetCostBy(e1,function(e,tp,base)
    local n=s.n(tp)
    if n<2 then return base end
    for _=1,n do base=base:gsub("{B}","",1) end
    return base
  end)
  e1:SetOperation(function(e,tp)
    -- [の間] このターン. 놓이는 곳만 바뀌고 「バニッシュされたとき」는 발동(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DOUBLE_MINUS)
    e1:SetTargetRange(1,0)
    e1:SetValue(1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_MOVE_REDIRECT)
    e2:SetTargetRange(0,LOCATION_SZONE)
    e2:SetTarget(function(e3,x) return x:IsSigni() end)
    e2:SetValue(aux.REDIRECT.BANISH_TO_TRASH)
    e2:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
