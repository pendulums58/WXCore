-- WXEX2-15 まじかるあーや！ＩＶ
-- 【自】：あなたのアタックフェイズ開始時、あなたの【トラップ】１つを対象とし、それを表向きにし《トラップアイコン》を発動してもよい。そうした場合、あなたのデッキの上からカードを３枚見る。その中から１枚を【トラップ】としてあなたのシグニゾーンに設置し、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ターン１回》ホログラフ《アタックフェイズアイコン》《コインアイコン》：カードを１枚引く。あなたのデッキの一番上を公開する。それが＜トリック＞のシグニの場合、このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- 《トラップアイコン》이 없는 【トラップ】도 뒤집을 수 있고 「そうした場合」도 된다(FAQ 3). 덱이 모자라면 있는 만큼(FAQ 4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_TRAP,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    Duel.OpenTrap(tc)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x then Duel.SetTrap(x,tp) end
    for y in Duel.SelectOrder(tp,g:Filter(function(w) return w~=x end,nil)):Iter() do Duel.SendToDeckBottom(y) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetProperty(EFFECT_FLAG_COIN_TECH)  -- コイン技「ホログラフ」
  e2:SetRange(LOCATION_LRIG)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local x=aux.HolographTop(tp)
    if not x then return end
    Duel.RevealCards(x)
    if not (x:IsSigni() and x:IsClass(0,RACE_TRICK)) then return end
    -- [まで] このターン、次に
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
