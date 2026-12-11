-- WX26-CP1-019 ヴィオラ クロス ネージュ クレイモアスマッシャー
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のパワー10000以下のシグニ１体を対象とし、それを手札に戻す。あなたのデッキの上からカードを５枚見る。その中から＜プリオケ＞のカードを１枚までエナゾーンに置き、白の＜プリオケ＞のカードを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ②対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。あなたのデッキの上からカードを５枚見る。その中から＜プリオケ＞のカードを１枚までエナゾーンに置き、黒の＜プリオケ＞のカードを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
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
  -- 대상이 없어도 쓸 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,0,1,nil)
    else Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local white=e:GetLabel()==0
    if tc and tc:IsRelateToEffect(e) then
      if white then Duel.SendToHand(tc) else aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
    end
    look_ena_hand(tp,5,function(x) return prioke(x) and x:IsColor(white and COLOR_WHITE or COLOR_BLACK) end)
  end)
  c:RegisterEffect(e1)
end
