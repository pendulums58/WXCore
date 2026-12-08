-- WXDi-CP02-079 明星ヒマリ
-- 【自】：あなたのアタックフェイズ開始時、あなたの他の＜ブルアカ＞のシグニ１体を対象とし、アップ状態のこのシグニをダウンしてもよい。そうした場合、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手は手札を１枚捨てる。」を得る。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and not e:GetHandler():IsDown()
      and Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SZONE) and not h:IsDown()) then return end
    Duel.Down(h)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local g=Effect.CreateEffect(tc)
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Ability(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2,tp2) aux.Discard(1-tp2,1) end)
      g:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(4000)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsType(TYPE_LRIG) end,tp,0,LOCATION_SIGNI+LOCATION_LRIG,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local d=Effect.CreateEffect(e:GetHandler())
    d:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    d:SetDescription(aux.Ability(id,2))
    d:SetCode(EVENT_ATTACK)
    d:SetReset(RESET_PHASE+PHASE_END)
    d:SetOperation(function(e2,tp2)
      if Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(tp2,aux.Stringid(id,0)) then
        aux.Discard(tp2,3)
      else
        Duel.NegateAttack()
      end
    end)
    tc:RegisterEffect(d)
  end)
  c:RegisterEffect(lb)
end
