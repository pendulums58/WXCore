-- WXDi-CP02-056 早瀬ユウカ
-- 【常】：対戦相手のターンの間、対戦相手の効果によってあなたの＜ブルアカ＞のシグニ１体が場を離れる場合、「手札を２枚捨てる」を行ってもよい。そうした場合、代わりにターン終了時まで、このシグニはこの能力を失う。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、カードを２枚引き、手札を１枚捨てる。
-- 【絆起】アップ状態のルリグ２体をダウンする：カードを１枚引く。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local function all_ba(tp)
  local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not ba(x) end,nil):GetCount()==0
end
aux.LEAVE_GUARD_OPS[id]=function(ge,c)
  local tp=ge:GetHandlerPlayer()
  aux.Discard(tp,2)
  local h=ge:GetHandler()
  if h:IsLocation(LOCATION_SZONE) then
    -- [まで] ターン終了時まで(FAQ 5: 1体に適用すると能力を失うため2体目以降は不可)
    local l=Effect.CreateEffect(h)
    l:SetType(EFFECT_TYPE_SINGLE)
    l:SetCode(EFFECT_LOSE_ABILITY)
    l:SetReset(RESET_PHASE+PHASE_END)
    h:RegisterEffect(l)
  end
end
function s.initial_effect(c)
  local function guard_con(e)
    local tp=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=tp and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=2
  end
  -- [の間] 【常】 他の＜ブルアカ＞シグニ用(FIELD) + 自身用(SINGLE, FAQ 5/6)
  local e1a=Effect.CreateEffect(c)
  e1a:SetType(EFFECT_TYPE_FIELD)
  e1a:SetDescription(aux.Ability(id,0))
  e1a:SetCode(EFFECT_LEAVE_GUARD)
  e1a:SetRange(LOCATION_SZONE)
  e1a:SetTargetRange(LOCATION_SZONE,0)
  e1a:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end)
  e1a:SetCondition(guard_con)
  c:RegisterEffect(e1a)
  local e1b=Effect.CreateEffect(c)
  e1b:SetType(EFFECT_TYPE_SINGLE)
  e1b:SetDescription(aux.Ability(id,0))
  e1b:SetCode(EFFECT_LEAVE_GUARD)
  e1b:SetRange(LOCATION_SZONE)
  e1b:SetCondition(guard_con)
  c:RegisterEffect(e1b)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and all_ba(tp) end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,2) aux.Discard(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(aux.BondCon(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsDown() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end))
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsDown() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2))
  end)
  e3:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e3)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:IsDown() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(lb)
end
