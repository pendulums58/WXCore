-- WX26-CP1-085 葉加瀬まなび
-- 【自】：あなたのターン終了時、あなたのデッキの一番上を公開する。そのカードがレベル２以下の＜プリオケ＞のシグニの場合、【エナチャージ１】をする。
-- 【歌のカケラ】：対戦相手のシグニ１体と、対戦相手のエナゾーンからシグニ１枚を対象とし、それらの場所を入れ替える。この方法で場に出たシグニの【出】能力は発動しない。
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
  local e1=trig(c,0,EVENT_TURN_END,LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and prioke_signi(x) and x:GetLevel()<=2 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 「場所を入れ替える」: 장의 시그니는 에나로, 에나의 시그니는 그 존에(【出】은 발동하지 않는다)
  aux.AddSong(c,function(e,tp)
    local a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    local b=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
    if not (a and b) then return end
    local z=a:GetZone()
    if not Duel.CanPutInstead(b,a) then return end
    Duel.SendToEna(a,REASON_EFFECT)
    if b:IsLocation(LOCATION_ENA) then Duel.PutOnField(b,1-tp,true,false,false,z) end
  end)
end
