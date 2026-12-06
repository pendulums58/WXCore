-- WXDi-P15-049 コードオーダー　メル//THE DOOR
-- 【ライズ】あなたの＜解放派＞のシグニ１体の上に置く
-- 【自】：このシグニが場を離れたとき、あなたのトラッシュからこのシグニの下にあったシグニ１枚を対象とし、《無》《無》を支払ってもよい。そうした場合、それをダウン状態で場に出す。それの【出】能力は発動しない。
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
function s.initial_effect(c)
  aux.AddRise(c,s.kai)
  -- 아래 카드는 룰 처리로 트래시에 간 뒤 이 능력으로 낼 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local h=e:GetHandler()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:WasUnder(h) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.CanPayEna(tp,"{C}{C}")) or not Duel.SelectYesNo(tp) then return end
    if (Duel.PayEna(tp,"{C}{C}")) and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp,true,true) end
  end)
  c:RegisterEffect(e1)
  -- 2체면 따로 처리되어 2장째는 조건을 다시 본다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
    if g:GetCount()>=2 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
