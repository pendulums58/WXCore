-- WXEX2-34 羅輝石　フォスフィラ
-- 【自】：このシグニがアタックしたとき、あなたの場にある＜鉱石＞のシグニ１体につきカードを１枚引き、あなたの場にある他の＜宝石＞のシグニ１体につき【エナチャージ１】をする。
-- 【出】《赤》：このシグニをチアガールにする。
-- 【起】《ターン１回》《赤》：あなたのトラッシュからレベルの異なる＜鉱石＞のシグニ２枚を対象とし、それらを手札に加える。
-- ライフバースト：カードを１枚引き、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- ＜宝石＞이면서 ＜鉱石＞인 시그니는 양쪽에 센다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local a=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KOUSEKI),tp,LOCATION_SZONE,0,nil):GetCount()
    local b=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_HOUSEKI),tp,LOCATION_SZONE,0,h):GetCount()
    if a>0 then Duel.Draw(tp,a) end
    if b>0 then Duel.EnaCharge(tp,b) end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{R}")
  -- 2장이 아니면 대상으로 하지 않는다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{R}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lv,n={},0
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KOUSEKI),tp,LOCATION_TRASH,0,nil):Iter() do
      if not lv[x:GetLevel()] then lv[x:GetLevel()]=true n=n+1 end
    end
    if n<2 then return end
    Duel.SetSelectCheck(aux.DistinctLevels)
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KOUSEKI),tp,LOCATION_TRASH,0,2,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e9)
end
