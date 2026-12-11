-- WX26-CP1-024 赤の女王＆白の女王
-- このアーツを使用する際、あなたのエナゾーンから＜プリオケ＞のカード３枚をトラッシュに置いてもよい。
-- 以下の２つから１つを選ぶ。このアーツを使用する際に＜プリオケ＞のカード３枚をトラッシュに置いていた場合、代わりに２つ選ぶ。
-- ①あなたの＜プリオケ＞のシグニ１体を対象とし、ターン終了時まで、それのパワーを＋10000し、それは「【常】《相手ターン》：【シャドウ】」を得る。（そのシグニは対戦相手によって対象にされない）
-- ②対戦相手のパワー10000以上のシグニ１体を対象とし、それをダウンする。
local s,id=GetID()
local function prioke(x) return x:IsClass(0,RACE_PRIOKE) end  -- ＜プリオケ＞のカード
local function prioke_signi(x) return x:IsSigni() and prioke(x) end
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 「次のあなたのアタックフェイズ開始時」 한 번
local function next_attack_phase(e,tp,op)
  local done=false
  local g=Effect.CreateEffect(e:GetHandler())
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(e:GetDescription())
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 and not done end)
  g:SetOperation(function(e2,tp2)
    if done then return end
    done=true
    op(e,tp2)  -- 등록한 효과는 핸들러가 없어 원래 효과를 넘긴다
  end)
  Duel.RegisterEffect(g,tp)
end
-- 「手札から＜プリオケ＞のカードを１枚捨ててもよい。そうした場合」
local function discard_prioke(tp,n)
  n=n or 1
  local g=Duel.GetMatchingGroup(prioke,tp,LOCATION_HAND,0,nil)
  if g:GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT+REASON_DISCARD)==n
end
-- 「デッキの上からカードを５枚見る。その中から＜プリオケ＞のカードを１枚までエナゾーンに置き、<색>の＜プリオケ＞のカードを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く」
local function look_ena_hand(tp,n,hand_filter)
  local g=Duel.GetDecktopGroup(tp,n)
  if g:GetCount()==0 then return end
  Duel.ConfirmCards(tp,g)
  local a=Duel.SelectCards(tp,g:Filter(prioke,nil),0,1)
  if a:GetCount()>0 then Duel.SendToEna(a,REASON_EFFECT) end
  local b=Duel.SelectCards(tp,g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and hand_filter(x) end,nil),0,1)
  if b:GetCount()>0 then
    Duel.RevealCards(b)
    Duel.SendToHand(b)
  end
  local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 「使用する際、エナゾーンから＜プリオケ＞のカード３枚をトラッシュに置いてもよい」
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(0)
    local g=Duel.GetMatchingGroup(prioke,tp,LOCATION_ENA,0,nil)
    if g:GetCount()>=3 and Duel.SelectYesNo(tp) then
      Duel.SendToTrash(Duel.SelectCards(tp,g,3,3),REASON_COST)
      e:SetLabel(1)
    end
  end)
  e1:SetOperation(function(e,tp)
    local n=e:GetLabel()==1 and 2 or 1
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,n,n,aux.Stringid(id,0),aux.Stringid(id,1))) do m=m|(1<<i) end
    if m&1~=0 then
      local tc=Duel.SelectTarget(tp,prioke_signi,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
      if tc then
        -- [まで] ターン終了時まで. 「【常】《相手ターン》：【シャドウ】」
        aux.AddPower(e,tc,10000)
        local sh=Effect.CreateEffect(e:GetHandler())
        sh:SetType(EFFECT_TYPE_SINGLE)
        sh:SetCode(EFFECT_SHADOW)
        sh:SetRange(LOCATION_SIGNI)
        sh:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
        sh:SetReset(RESET_PHASE+PHASE_END)
        tc:GrantEffect(sh)
      end
    end
    if m&2~=0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then Duel.Down(tc) end
    end
  end)
  c:RegisterEffect(e1)
end
