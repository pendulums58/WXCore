-- WXDi-CP02-026 浦和ハナコ[禁じられた遊びを始めましょう]
-- 【出】：次の対戦相手のターン終了時まで、このルリグは「【常】：あなたのシグニのパワーを＋5000する。」を得る。
-- 【出】：あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。
-- 【絆出】：あなたのデッキの上からカードを７枚見る。その中から＜ブルアカ＞のカード１枚を公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    -- [の間] 【常】 次の対戦相手のターン終了時まで(FAQ 1: 나중에 나온 시그니도 +5000)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetCode(EFFECT_UPDATE_POWER)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetTargetRange(LOCATION_SZONE,0)
    g:SetTarget(function(e2,x) return x:IsSigni() end)
    g:SetValue(5000)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,7,ba,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
  end)
  c:RegisterEffect(e3)
end
