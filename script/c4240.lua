-- WX26-CP1-068 馳川はやて
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜プリオケ＞のシグニがある場合、以下の２つから２つまで選ぶ。
-- ①手札を１枚捨てる。そうした場合、カードを１枚引く。
-- ②手札を１枚捨てる。そうした場合、【エナチャージ１】をする。
-- 【歌のカケラ】：《無》を支払ってもよい。そうした場合、このターン、次にあなたのルリグがアタックしたとき、そのアタックの間、対戦相手は【ガード】ができない。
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
  local e1=trig(c,0,EVENT_ATTACK)
  e1:SetCondition(function(e) return other_prioke(e) end)
  e1:SetOperation(function(e,tp)
    for _,i in ipairs(Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1))) do
      if aux.Discard(tp,1)>0 then
        if i==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
      end
    end
  end)
  c:RegisterEffect(e1)
  aux.AddSong(c,function(e,tp)
    if not (Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}")) then return end
    -- [の間] 「このターン、次にあなたのルリグがアタックしたとき、そのアタックの間」
    local done=false
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,1))
    g:SetCode(EVENT_ATTACK)
    g:SetCondition(function(e2,tp2,eg)
      local x=eg:GetFirst()
      return not done and x and x:GetControler()==tp2 and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG))
    end)
    g:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      local n=Effect.CreateEffect(e:GetHandler())
      n:SetType(EFFECT_TYPE_FIELD)
      n:SetCode(EFFECT_CANNOT_GUARD)
      n:SetTargetRange(0,1)
      n:SetReset(RESET_ATTACK)
      Duel.RegisterEffect(n,tp2)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
end
