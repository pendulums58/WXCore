-- WX26-CP1-001 FUTURE SESSION
-- 以下の３つから１つを選ぶ。《リコレクトアイコン》［４枚以上］代わりに２つまで選ぶ。（上から順番に行う）
-- ①【シグニバリア】１つを得る。
-- ②あなたのデッキの上からカードを５枚見る。その中からカードを２枚まで手札に加え、＜プリオケ＞のカードを１枚までエナゾーンに置き、残りを好きな順番でデッキの一番下に置く。
-- ③次のあなたのアタックフェイズ開始時、あなたの＜プリオケ＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。」を得る。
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
  -- 같은 것은 두 번 고를 수 없다, 위에서부터(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,recollect(tp,4) and 2 or 1,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then Duel.GainBarrier(tp,0,1) end
    if m&2~=0 then
      local g=Duel.GetDecktopGroup(tp,5)
      if g:GetCount()>0 then
        Duel.ConfirmCards(tp,g)
        local a=Duel.SelectCards(tp,g,0,2)
        if a:GetCount()>0 then Duel.SendToHand(a) end
        local b=Duel.SelectCards(tp,g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and prioke(x) end,nil),0,1)
        if b:GetCount()>0 then Duel.SendToEna(b,REASON_EFFECT) end
        local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
        if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
      end
    end
    if m&4~=0 then
      next_attack_phase(e,tp,function(e2,tp2)
        local tc=Duel.SelectTarget(tp2,prioke_signi,tp2,LOCATION_SIGNI,0,1,1,nil):GetFirst()
        if not tc then return end
        -- [まで] ターン終了時まで
        local g=Effect.CreateEffect(e2:GetHandler())
        g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
        g:SetDescription(aux.Stringid(id,2))
        g:SetCode(EVENT_ATTACK)
        g:SetTarget(function(e3,tp3,eg,ep,ev,re,r,rp,chk)
          if chk==0 then return true end
          Duel.SelectTarget(tp3,Card.IsSigni,tp3,0,LOCATION_SIGNI,1,1,nil)
        end)
        g:SetOperation(function(e3,tp3)
          local x=Duel.GetFirstTarget()
          if x and x:IsRelateToEffect(e3) then Duel.SendToTrash(x,REASON_EFFECT) end
        end)
        g:SetReset(RESET_PHASE+PHASE_END)
        tc:GrantEffect(g)
      end)
    end
  end)
  c:RegisterEffect(e1)
end
