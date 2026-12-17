-- WXDi-CP01-050 コード２４３４　ロゼミ ラブロック
-- 【自】《ターン１回》：あなたのシグニ１体がトラッシュから場に出たとき、カードを１枚引き、手札を１枚捨てる。
-- 【起】手札から＜バーチャル＞のシグニを２枚捨てる：このカードをトラッシュから場に出す。（この能力はこのカードがトラッシュにある場合にしか使用できない）
-- ライフバースト：あなたのトラッシュから＜バーチャル＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- 이 카드의 【起】로 트래시에서 나와도 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    for x in eg:Iter() do if x:IsSigni() and x:GetControler()==tp and x:IsPreviousLocation(LOCATION_TRASH) then return true end end
    return false
  end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_TRASH)
  e2:SetCost(aux.DiscardCost(2,virtual))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,virtual,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 or not Duel.PutOnField(tc,tp) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(lb)
end
