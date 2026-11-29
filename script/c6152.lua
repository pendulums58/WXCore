-- WXEX2-39 大幻蟲　フナシム
-- 【自】：このシグニがアタックしたとき、手札から＜凶蟲＞のシグニを好きな枚数捨てる。この方法でカードを１枚以上捨てた場合、捨てた枚数に１を加えた枚数のカードを引く。
-- 【出】《青》：このシグニをチアガールにする。
-- 【自】：このカードがコストか＜凶蟲＞のシグニの効果によって手札からトラッシュに置かれたとき、このシグニをトラッシュから場に出してもよい。
-- ライフバースト：手札を１枚捨てる。対戦相手は手札を２枚捨てる。
local s,id=GetID()
s.kyouchu=aux.ClassFilter(0,RACE_KYOUCHU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(s.kyouchu,tp,LOCATION_HAND,0,nil)
    local d=Duel.SelectDiscard(tp,0,g:GetCount(),s.kyouchu)
    local n=d:GetCount()>0 and Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD) or 0
    if n>0 then Duel.Draw(tp,n+1) end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{U}")
  -- 자기 【自】로 버린 이 카드도 낼 수 있다(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_TO_TRASH)
  e3:SetCondition(function(e,tp,eg,ep,ev,re,r)
    if not e:GetHandler():IsPreviousLocation(LOCATION_HAND) then return false end
    if r&REASON_COST~=0 then return true end
    local rc=re and re:GetHandler()
    return r&REASON_EFFECT~=0 and rc and s.kyouchu(rc)
  end)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    aux.Discard(tp,1)
    aux.Discard(1-tp,2)
  end)
  c:RegisterEffect(e9)
end
