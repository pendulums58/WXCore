-- SPDi01-47 RANDOM BAD
-- カードを１枚引き、対戦相手は手札を１枚捨てる。あなたの場に＜うちゅうのはじまり＞のルリグが３体いる場合、代わりにカードを１枚引き、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 조건을 맞추면 뒷부분만(1장 뽑기, FAQ 1)
  e1:SetOperation(function(e,tp)
    local team=Duel.IsTeam(tp,"うちゅうのはじまり")
    Duel.Draw(tp,1)
    if not team then aux.Discard(1-tp,1) return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil),1,1)
    if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  -- 대상이 없어도 버리기는 한다(FAQ 2)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e2)
end
