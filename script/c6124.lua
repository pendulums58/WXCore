-- WXEX2-11 レイラ＝オーバードライブ
-- 【ライド】
-- 【常】：このルリグはドライブ状態でもアタックできる。
-- 【常】：このルリグがドライブ状態であるかぎり、対戦相手は【ガード】ができない。
-- 【出】：あなたのトラッシュから＜乗機＞のシグニを２枚まで対象とし、それらを手札に加える。
-- 【起】《ターン１回》《アタックフェイズアイコン》《コインアイコン》：ターン終了時まで、このルリグはあなたのすべての＜乗機＞のシグニに乗り、あなたのすべてのドライブ状態のシグニは【ダブルクラッシュ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRide(c,aux.Ability(id,0))
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_DRIVE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  c:RegisterEffect(e1)
  -- [の間] 【常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CANNOT_GUARD)
  e2:SetRange(LOCATION_LRIG)
  e2:SetTargetRange(0,1)
  e2:SetCondition(function(e) return e:GetHandler():IsDrive() end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_JOUKI),tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,4))
  e4:SetRange(LOCATION_LRIG)
  e4:SetTiming(TIMING_ATTACK)
  e4:SetCountLimit(1)
  e4:SetCoinCost(1)
  e4:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_JOUKI),tp,LOCATION_SZONE,0,nil):Iter() do Duel.Ride(x,true) end
    -- [まで] 처리할 때 ドライブ状態인 시그니(FAQ 1)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsDrive() end,tp,LOCATION_SZONE,0,nil):Iter() do
      aux.GrantKeyword(e,x,EFFECT_DOUBLE_CRUSH)
    end
  end)
  c:RegisterEffect(e4)
end
