-- WX26-CP1-023 エスコート ダイヤモンド
-- 以下の２つから１つを選ぶ。
-- ①あなたの場にシグニがない場合、あなたの手札から＜プリオケ＞のシグニ１枚を場に出す。この方法で場に出たシグニの【出】能力は発動しない。
-- ②あなたの場に＜プリオケ＞のシグニがある場合、このターン、あなたは対戦相手のルリグによってダメージを受けない。（このアーツを使用した時にだけ＜プリオケ＞のシグニがあれば条件を満たす）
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
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      if Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then return end
      local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(prioke_signi,tp,LOCATION_HAND,0,nil),1,1):GetFirst()
      if x then Duel.PutOnField(x,tp,true) end
      return
    end
    -- 쓸 때만 본다
    if Duel.GetMatchingGroup(prioke_signi,tp,LOCATION_SIGNI,0,nil):GetCount()==0 then return end
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetValue(aux.DAMAGE.OPP_LRIG)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
