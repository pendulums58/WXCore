-- SPDi43-19 轟砲　Wプロジェクター
-- 【自】《ターン１回》：あなたの《VJ.WOLF 3rdVerse-ULT》がダウンしたとき、あなたの場にあるシグニのパワーの合計が30000以上の場合、【エナチャージ１】をする。
-- 【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、あなたのルリグ１体を対象とし、《緑》を支払ってもよい。そうした場合、それをアップする。
local s,id=GetID()
local WOLF=936
function s.initial_effect(c)
  -- 조건은 처리할 때 본다. 못 맞춰도 발동은 한 것(FAQ 1). 2체면 둘 다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BECAME_DOWN)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:GetControler()==tp and x:IsCardName(WOLF) and x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local n=0
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do n=n+x:GetPower() end
    if n>=30000 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{G}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}") then Duel.Up(tc) end
  end)
  c:RegisterEffect(e2)
end
