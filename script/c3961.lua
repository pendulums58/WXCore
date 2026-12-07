-- WX25-P1-104 コードオールド　ハンマフェイク
-- 【自】：あなたのメインフェイズの間、このカードがあなたの＜古代兵器＞のシグニの効果によってデッキからトラッシュに置かれたとき、このカードをトラッシュから場に出してもよい。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持たないレベル２以下のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local m1=Effect.CreateEffect(c)
  m1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  m1:SetDescription(aux.Ability(id,0))
  m1:SetCode(EVENT_TO_TRASH)
  m1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if not (r&REASON_EFFECT~=0 and rp==tp and e:GetHandler():IsPreviousLocation(LOCATION_MDECK) and Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN and re) then return false end
    local src=re:GetHandler()
    return src and src:IsSigni() and src:IsClass(0,RACE_KODAIHEIKI)
  end)
  m1:SetOperation(function(e,tp)
    -- 덱이 0장이 되면 리프레시가 먼저라 나오지 못한다(FAQ 1)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) and Duel.SelectYesNo(tp) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(m1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() and x:GetLevel()<=2 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(lb)
end
