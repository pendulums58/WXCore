-- WX25-P2-061 コードアンシエンツ　ティンダロス
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のデッキの上からカードを４枚トラッシュに置く。このターンにこのシグニがトラッシュから場に出ていた場合、代わりに対戦相手のデッキの上からカードを６枚トラッシュに置く。
-- 【自】：あなたのメインフェイズの間、このカードがあなたの効果によってデッキからトラッシュに置かれたとき、《黒》を支払ってもよい。そうした場合、このカードをトラッシュから場に出す。
-- ライフバースト：対戦相手のレベル２以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local n=(h:IsEnteredThisTurn() and h:IsPreviousLocation(LOCATION_TRASH)) and 6 or 4
    Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,n),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_DECK_TO_TRASH)
  e2:SetRange(LOCATION_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN and rp==tp and eg:IsContains(e:GetHandler())
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_TRASH) or not Duel.CanPutAll(Group.CreateGroup(h),tp) then return end
    if Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
