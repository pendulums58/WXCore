-- WXEX2-14 ミルルン・アラヤ
-- 【自】：このルリグがアタックしたとき、あなたのトラッシュから＜原子＞のシグニ１枚とスペル１枚を対象とし、それらを手札に加える。
-- 【起】《ターン１回》《無》：あなたの手札からコストの合計が４以下のスペル１枚をコストを支払わずに限定条件を無視して使用する。
-- 【起】《アタックフェイズアイコン》エクシード２：いずれかのプレイヤーのトラッシュからコストの合計が４以下のスペル１枚を対象とし、それをコストを支払わずに限定条件を無視して使用する。
local s,id=GetID()
s.cheap=function(x) return x:IsType(TYPE_SPELL) and x:GetCostTotal()<=4 end
function s.initial_effect(c)
  -- 한쪽만 있으면 그것만, 있으면 반드시(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_GENSHI),tp,LOCATION_TRASH,0,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_SPELL) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 적힌 코스트만 본다(FAQ 3). 늘어난 코스트는 따로(FAQ 4): UseFree는 코스트 없이 쓰는 것으로 근사
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(s.cheap,tp,LOCATION_HAND,0,nil),0,1):GetFirst()
    if x then Duel.UseFree(x,tp) end
  end)
  c:RegisterEffect(e2)
  -- 쓴 스펠은 주인의 트래시로(FAQ 5)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetExceedCost(2)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.cheap,tp,LOCATION_TRASH,LOCATION_TRASH,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.UseFree(tc,tp) end
  end)
  c:RegisterEffect(e3)
end
