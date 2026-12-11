-- WX26-CP1-066 トーマ
-- 【自】：あなたのターン終了時、次の対戦相手のターン終了時まで、このシグニのパワーをあなたのエナゾーンにある＜プリオケ＞のカード１枚につき＋1000する。その後、このシグニのパワーが15000以上の場合、このシグニを場からトラッシュに置き、あなたの場に他の＜プリオケ＞のシグニがある場合、【ルリグバリア】１つを得る。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
local function prioke(x) return x:IsClass(0,RACE_PRIOKE) end  -- ＜プリオケ＞のカード
local function prioke_signi(x) return x:IsSigni() and prioke(x) end
-- 「このシグニが＜プリオケ＞のシグニの効果によって場に出ていた場合」
local function by_prioke(e,tp,eg,ep,ev,re) return re~=nil and re:GetHandler() and prioke_signi(re:GetHandler()) end
-- 「あなたの場にあるすべてのシグニが＜プリオケ＞」(이 시그니만이어도. FAQ 1)
local function all_prioke(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not prioke(x) end,tp,LOCATION_SIGNI,0,nil):GetCount()==0 end
local function other_prioke(e) local h=e:GetHandler() return Duel.GetMatchingGroup(function(x) return x~=h and prioke_signi(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0 end
local function my_attack_start(e,tp) return Duel.GetTurnPlayer()==tp end
local function lose(e,x,n)
  local l=Effect.CreateEffect(e:GetHandler())
  l:SetType(EFFECT_TYPE_SINGLE)
  l:SetCode(EFFECT_LOSE_ABILITY)
  l:SetReset(RESET_PHASE+PHASE_END,n or 1)
  x:RegisterEffect(l)
end
local function trig(c,idx,code,range)
  local e=Effect.CreateEffect(c)
  e:SetType((range and EFFECT_TYPE_FIELD or EFFECT_TYPE_SINGLE)+EFFECT_TYPE_TRIGGER_F)
  e:SetDescription(aux.Ability(id,idx))
  e:SetCode(code)
  if range then e:SetRange(range) end
  return e
end
local function discard_prioke_cost(n)
  return function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(prioke,tp,LOCATION_HAND,0,nil)
    if chk==0 then return g:GetCount()>=n end
    Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_COST+REASON_DISCARD)
  end
end
local function ena_prioke_cost(n)
  return function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(prioke,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>=n end
    Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_COST)
  end
end
-- 「あなたのエナゾーンから＜プリオケ＞のカード１枚をトラッシュに置いてもよい。そうした場合」
local function pay_ena_prioke(tp)
  local g=Duel.GetMatchingGroup(prioke,tp,LOCATION_ENA,0,nil)
  if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0
end
local function to_ul(x) return x:IsSigni() and x:IsUp() end
-- 라이프 버스트: 「対戦相手のシグニ１体を対象とし、あなたのエナゾーンから＜プリオケ＞のカード１枚をトラッシュに置いてもよい。そうした場合、…」
local function lb_pay(c,filt,op)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,filt,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if pay_ena_prioke(tp) and tc and tc:IsRelateToEffect(e) then op(e,tc) end
  end)
  c:RegisterEffect(lb)
end
-- 라이프 버스트 「どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それを…。②…」
local function lb_choice(c,op1,op2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,to_ul,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==1 then op2(e,tp) return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then op1(e,tc) end
  end)
  c:RegisterEffect(lb)
end
function s.initial_effect(c)
  -- 발동할 때 센 값 그대로(FAQ 2). 15000 이상이면 강제로 트래시(FAQ 1)
  local e1=trig(c,0,EVENT_TURN_END,LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    local n=Duel.GetMatchingGroup(prioke,tp,LOCATION_ENA,0,nil):GetCount()
    if n>0 then
      local p=aux.AddPower(e,h,1000*n)
      p:SetReset(RESET_PHASE+PHASE_END,2)  -- [まで] 次の対戦相手のターン終了時まで
    end
    if h:GetPower()>=15000 then
      local other=other_prioke(e)
      Duel.SendToTrash(h,REASON_EFFECT)
      if other then Duel.GainBarrier(tp,1,1) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(lb)
end
