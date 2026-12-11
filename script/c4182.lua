-- WX26-CP1-010 Monochrome Eden
-- あなたのトラッシュから《ガードアイコン》を持たないカード１枚を対象とし、それを手札に加える。対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。
-- 《リコレクトアイコン》［４枚以上］追加で手札から＜プリオケ＞のカードを１枚捨ててもよい。そうした場合、このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。（デッキが２枚以下の場合は置き換えられない）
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
  -- 위에서 패에 넣은 카드도 버릴 수 있다(FAQ 1). 부여한 【自】로 파워가 0 이하면 어택 처리는 없다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local mine=g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) end,nil)
    if mine:GetCount()>0 then Duel.SendToHand(mine) end
    local tc=g:Filter(function(x) return x:IsLocation(LOCATION_SIGNI) end,nil):GetFirst()
    if tc then
      -- [まで] ターン終了時まで
      local a=Effect.CreateEffect(e:GetHandler())
      a:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      a:SetDescription(aux.Stringid(id,0))
      a:SetCode(EVENT_ATTACK)
      a:SetOperation(function(e2)
        local h=e2:GetHandler()
        if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e2,h,-20000) end
      end)
      a:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(a)
    end
    if recollect(tp,4) and discard_prioke(tp) then
      -- [の間] 「このターン、次に」: 덱이 2장 이하면 대신하지 못한다(코어)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
      e1:SetTargetRange(1,0)
      e1:SetLabel(3)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e1)
end
