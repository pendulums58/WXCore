-- WXEX2-46 コードオーダー　ＰＰＡパイ
-- 【自】：このシグニがアタックしたとき、あなたの【アクセ】１枚につき【エナチャージ１】をする。
-- 【出】《緑》：このシグニをチアガールにする。
-- 【起】《ターン１回》あなたの【アクセ】１枚をトラッシュに置く：あなたのデッキから＜調理＞のシグニ１枚を探して場に出し、デッキをシャッフルする。
-- ライフバースト：あなたのトラッシュから＜調理＞のシグニを２枚まで対象とし、それらをエナゾーンに置く。
local s,id=GetID()
s.chouri=aux.ClassFilter(0,RACE_CHOURI)
function s.initial_effect(c)
  -- 덱이 모자라면 있는 만큼(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_ACCE,0,nil):GetCount()
    if n>0 then Duel.EnaCharge(tp,n) end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{G}")
  -- 붙어 있는 【アクセ】만(장의 《アクセアイコン》 시그니는 안 된다. FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_ACCE,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,s.chouri,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.chouri,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e9:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToEna(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
