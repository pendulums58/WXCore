-- WX24-D3-04 コード・ピルルク・Ω2
-- 【起】《ターン２回》手札から青のシグニを１枚捨てる：対戦相手の手札を１枚見ないで選び、捨てさせる。
-- 【起】《ゲーム１回》《青×0》：対戦相手のルリグ１体とシグニ１体を対象とし、それらを凍結する。
local s,id=GetID()
local function us(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(2)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(us,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,us),REASON_COST+REASON_DISCARD)
  end)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  -- 시그니가 없으면 루리그만(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Freeze(x) end end
  end)
  c:RegisterEffect(e2)
end
