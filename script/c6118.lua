-- WXEX2-05 祈願の使者　サシェ・プレンヌ
-- 【常】：あなたの＜宇宙＞のレゾナは【アサシン】を得る。
-- 【自】《ターン１回》：あなたのレゾナ１体が場を離れたとき、あなたのデッキから＜宇宙＞のシグニ１枚を探して場に出し、デッキをシャッフルする。
-- 【起】《ターン１回》《アタックフェイズアイコン》《コインアイコン》：対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
s.uchu_resona=function(x) return x:IsSigni() and x:IsType(TYPE_RESONA) and x:IsClass(0,RACE_UCHU) end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ASSASSIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return s.uchu_resona(x) end)
  c:RegisterEffect(e1)
  -- 【自】 레조나가 있던 존이 아니어도 된다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_LEAVE_FIELD)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:GetOwner()==tp and x:IsType(TYPE_RESONA) end,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp)
    local x=aux.Search(tp,aux.ClassFilter(0,RACE_UCHU),1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCountLimit(1)
  e3:SetCoinCost(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
