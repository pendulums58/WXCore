-- WX25-P1-084 羅原　Rh
-- 【自】《相手ターン》《ターン１回》：あなたの＜原子＞のシグニ１体がバニッシュされたとき、対戦相手は手札を１枚捨てる。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
function s.initial_effect(c)
  local o1=Effect.CreateEffect(c)
  o1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  o1:SetDescription(aux.Ability(id,0))
  o1:SetCode(EVENT_BANISHED)
  o1:SetRange(LOCATION_SIGNI)
  o1:SetCountLimit(1)
  o1:SetCondition(function(e,tp,eg) return Duel.GetTurnPlayer()~=tp and eg:Filter(function(x) return x:GetPreviousControler()==tp and x:IsClass(0,RACE_GENSHI) end,nil):GetCount()>0 end)
  o1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(o1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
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
  c:RegisterEffect(lb)
end
