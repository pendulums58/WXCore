-- WX25-CP1-016 月雪ミヤコ[自走式閃光ドローン]
-- 【自】《ターン１回》：シグニかスペルの、コストか効果によってあなたが手札を１枚捨てたとき、カードを１枚引く。
-- 【起】《ゲーム１回》《青×0》：対戦相手のルリグ１体を対象とし、それを凍結する。次の対戦相手のターンの間、対戦相手はルリグの【起】能力を使用できない。
-- 【絆起】《ゲーム１回》《青×0》：カードを２枚引く。
local s,id=GetID()
local function lrig(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
function s.initial_effect(c)
  -- 2장 이상 버려도 한 번(《ターン１回》, FAQ 1). 《早瀬ユウカ》의 【起】 코스트도(FAQ 2), 【ガード】는 아니다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    if r&REASON_DISCARD==0 or r&REASON_GUARD~=0 or r&(REASON_COST+REASON_EFFECT)==0 or not re then return false end
    local h=re:GetHandler()
    if not (h and (h:IsType(TYPE_SIGNI) or h:IsType(TYPE_SPELL))) then return false end
    for x in eg:Iter() do if x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) then return true end end
    return false
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,lrig,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
    -- [の間] 次の対戦相手のターンの間. 그로우해도 그 턴은 쓸 수 없다(FAQ 4)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DISABLE_ABILITY)
    e1:SetTargetRange(0,LOCATION_LRIG+LOCATION_ASSIST)
    e1:SetTarget(function(e3,x) return lrig(x) end)
    e1:SetCondition(function() return Duel.GetTurnPlayer()~=tp end)
    e1:SetValue(ABILITY_IGNITION)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCondition(aux.BondCon())
  e3:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e3)
end
