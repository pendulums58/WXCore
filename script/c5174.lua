-- WXDi-P04-068 蒼魔　ハルファス
-- 【自】：このシグニがバニッシュされたとき、カードを１枚引く。
-- 【出】：あなたは手札を１枚捨てる。
-- （コストのない【出】能力は発動しないことを選べない）
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 패가 0장이어도 장에 남는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) aux.Discard(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) end,tp,0,LOCATION_SZONE+LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local fid=tc:GetFieldID()
    -- [の間] 「このターン」 그것이 어택할 때마다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x==tc and x:GetFieldID()==fid end)
    e1:SetOperation(function()
      local p=1-tp
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(p) and aux.Discard(p,3)==3 then return end
      Duel.NegateAttack()
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
