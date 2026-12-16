-- WXEX2-27 悲劇の駄姫　グズ子
-- 【自】：このルリグがアタックしたとき、あなたのトラッシュから＜遊具＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
-- 【起】《ターン１回》《アタックフェイズアイコン》《黒》：対戦相手のシグニ１体を対象とし、あなたの＜遊具＞のシグニ１体を場からトラッシュに置く。そうした場合、それをトラッシュに置く。
-- 【起】《ターン１回》ダイレクト《コインアイコン》：このターン、対戦相手がダメージを受けたとき、対戦相手はデッキの上からカードを２０枚トラッシュに置く。
local s,id=GetID()
s.yugu=aux.ClassFilter(0,RACE_YUGU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.yugu,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(s.yugu,tp,LOCATION_SZONE,0,nil),1,1):GetFirst()
    if not x or Duel.SendToTrash(x,REASON_EFFECT)==0 then return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetProperty(EFFECT_FLAG_COIN_TECH)  -- コイン技「ダイレクト」
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1)
  e3:SetCoinCost(1)
  e3:SetOperation(function(e,tp)
    -- [まで] このターン 【ダブルクラッシュ】여도 한 번(FAQ 1). 라이프 버스트보다 먼저(FAQ 2: 턴 플레이어 쪽 트리거)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,2))
    e1:SetCode(EVENT_DAMAGE)
    e1:SetCondition(function(e2,tp2,eg,ep) return ep~=tp end)
    e1:SetOperation(function() Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,20),REASON_EFFECT) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
