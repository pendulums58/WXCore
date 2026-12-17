-- WX26-CP1-003 TRIAD FORCE
-- 以下の３つから１つを選ぶ。《リコレクトアイコン》［４枚以上］代わりに２つまで選ぶ。（上から順番に行う）
-- ①あなたのセンタールリグのレベル１につきカードを１枚引くか、あなたのセンタールリグのレベル１につき【エナチャージ１】をする。
-- ②手札から＜プリオケ＞のカードを２枚捨ててもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。
-- ③次のあなたのアタックフェイズ開始時、あなたの＜プリオケ＞のシグニ１体を対象とし、ターン終了時まで、それは【アサシン】か【ダブルクラッシュ】を得る。（【アサシン】は、アタックすると正面のシグニとバトルをせず対戦相手にダメージを与える。【ダブルクラッシュ】は、アタックによるダメージでライフクロスを２枚クラッシュする）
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
    if m&1~=0 then
      local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
      local n=lc and lc:GetLevel() or 0
      -- 뽑기와 에나 차지를 나눌 수 없다(FAQ 2)
      if n>0 then
        if Duel.SelectOption(tp,aux.STR.DRAW,aux.STR.ENA_CHARGE)==0 then Duel.Draw(tp,n) else Duel.EnaCharge(tp,n) end
      end
    end
    -- ①에서 뽑은 카드도 버릴 수 있다(FAQ 3)
    if m&2~=0 and discard_prioke(tp,2) then Duel.Crush(1-tp,1) end
    if m&4~=0 then
      -- 무엇을 줄지는 발동할 때 고른다(FAQ 4)
      next_attack_phase(e,tp,function(e2,tp2)
        local tc=Duel.SelectTarget(tp2,prioke_signi,tp2,LOCATION_SIGNI,0,1,1,nil):GetFirst()
        if not tc then return end
        local code=Duel.SelectOption(tp2,tc,aux.STR.ASSASSIN,aux.STR.DOUBLE_CRUSH)==0 and EFFECT_ASSASSIN or EFFECT_DOUBLE_CRUSH
        aux.GrantKeyword(e2,tc,code)  -- [まで] ターン終了時まで
      end)
    end
  end)
  c:RegisterEffect(e1)
end
