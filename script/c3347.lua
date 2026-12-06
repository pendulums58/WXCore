-- WX24-P1-004 追憶浸火
-- 対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- 《リコレクトアイコン》［４枚以上］追加で対戦相手のシグニ１体を対象とする。このターン、それがアタックしたとき、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=aux.BanishPowerLimit(e,12000)
    s.a=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    s.b=recollect(tp,4) and Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() or nil
  end)
  e1:SetOperation(function(e,tp)
    if s.a and s.a:IsRelateToEffect(e) then Duel.Banish(s.a) end
    local b=s.b
    if not (b and b:IsRelateToEffect(e) and b:IsLocation(LOCATION_SIGNI)) then return end
    -- [の間] 「このターン」: 그 시그니(같은 객체)가 어택했을 때. 어택한 쪽의 「アタックしたとき」 뒤에 발동(FAQ 2)
    local fid=b:GetFieldID()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x and x:GetFieldID()==fid end)
    e1:SetOperation(function(e2,tp2,eg)
      local x=eg:GetFirst()
      if x and x:GetFieldID()==fid and x:IsLocation(LOCATION_SIGNI) and Duel.CanPayEna(tp2,"{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}") then Duel.Banish(x) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
