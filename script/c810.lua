-- SPDi10-28 ＴＯＯ　ＢＡDＬY
-- カードを１枚引き、対戦相手は手札を１枚捨てる。《リコレクトアイコン》［５枚以上］代わりにカードを１枚引き、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 리콜렉트를 맞춰도 뽑는 것은 1장(FAQ 1)
  e1:SetOperation(function(e,tp)
    local rc=recollect(tp,5)
    Duel.Draw(tp,1)
    if not rc then aux.Discard(1-tp,1) return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil),1,1)
    if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local fid=tc:GetFieldID()
    -- [まで] 「このターン」 그것이 어택했을 때마다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.LifeBurst(id))
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg) local a=eg:GetFirst() return a and a:GetFieldID()==fid end)
    e1:SetOperation(function(e2,tp2)
      local o=1-tp2
      if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(o) and aux.Discard(o,3)==3 then return end
      Duel.NegateAttack()
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
