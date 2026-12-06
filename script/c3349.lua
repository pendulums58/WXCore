-- WX24-P1-006 フローズン・ギア
-- 対戦相手のルリグかシグニ１体を対象とし、それをダウンする。
-- 《リコレクトアイコン》［４枚以上］追加で対戦相手のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、それをダウンする。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    s.a=Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil):GetFirst()
    s.b=recollect(tp,4) and Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() or nil
  end)
  e1:SetOperation(function(e,tp)
    if s.a and s.a:IsRelateToEffect(e) then Duel.Down(s.a) end
    local b=s.b
    if not (b and b:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp) then
      Duel.SendToTrash(Duel.SelectDiscard(1-tp,3,3),REASON_EFFECT+REASON_DISCARD)
    else
      Duel.Down(b)
    end
  end)
  c:RegisterEffect(e1)
end
