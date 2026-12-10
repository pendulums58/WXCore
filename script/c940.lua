-- SPDi43-17 コードハート　Lオンプアンプ
-- 【自】《ターン１回》：あなたの《MC.LION 3rdVerse-ULT》がダウンしたとき、あなたのデッキの上からカードを５枚見る。その中からスペル１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【自】：このシグニがアタックしたとき、このターンにあなたがスペルを使用していた場合、あなたのルリグ１体を対象とし、《白》を支払ってもよい。そうした場合、それをアップする。
local s,id=GetID()
local LION=934
function s.initial_effect(c)
  -- 2체면 둘 다 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BECAME_DOWN)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:GetControler()==tp and x:IsCardName(LION) and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,function(x) return x:IsType(TYPE_SPELL) end,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetSpellsUsedCount(tp)>0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}") then Duel.Up(tc) end
  end)
  c:RegisterEffect(e2)
end
