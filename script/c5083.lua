-- WXDi-P03-042 翠天姫　デメテル
-- 【ハーモニー】青のルリグ１体
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるシグニが持つ色が合計３種類以上ありこのシグニがアップ状態の場合、あなたの他のシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、ターン終了時まで、それは【ランサー】を得る。
-- 【自】《ターン１回》：あなたのターンの間、あなたの他のシグニ１体がバニッシュされたとき、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),1,function(x) return x:IsColor(COLOR_BLUE) end)
  -- 2색 시그니는 2종류(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    if Duel.GetTurnPlayer()~=tp or not e:GetHandler():IsUp() then return false end
    local col,n=0,0
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do col=col|x:GetColor() end
    for _,k in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do if col&k~=0 then n=n+1 end end
    return n>=3
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{G}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{G}{C}") then aux.GrantKeyword(e,tc,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  -- 이것과 같이 바니시돼도 발동(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.GetTurnPlayer()==tp and x~=e:GetHandler() and x:GetPreviousControler()==tp
  end)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
end
