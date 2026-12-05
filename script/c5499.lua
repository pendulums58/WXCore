-- WXDi-P09-065 コードイート　クリームソーダ
-- 【出】：対戦相手の場に凍結状態のシグニがある場合、対戦相手の手札を見る。あなたはその中から《ガードアイコン》を持たないカード１枚を選びデッキの一番下に置いてもよい。そうした場合、対戦相手はカードを１枚引く。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsFrozen() end,tp,0,LOCATION_SZONE,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    Duel.ConfirmCards(tp,h)
    local x=Duel.SelectCards(tp,h:Filter(function(y) return not y:HasGuardIcon() end,nil),0,1):GetFirst()
    if x then
      Duel.SendToDeckBottom(x,false)
      Duel.Draw(1-tp,1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsLocation(LOCATION_LRIG) end,tp,0,LOCATION_SZONE+LOCATION_LRIG,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] このターン. 어택할 때마다(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e3,tp3,eg) return eg:GetFirst()==tc end)
    e1:SetOperation(function()
      local p=1-tp
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(p) and aux.Discard(p,3)>=3 then return end
      Duel.NegateAttack()
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
