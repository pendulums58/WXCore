-- WX25-P3-014 解明の巫女　ユキ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に＜迷宮＞のシグニがある場合、能力を持たない対戦相手のシグニ１体を対象とし、《白》を支払ってもよい。そうした場合、それを手札に戻す。それがレベル２以下の場合、代わりにそれをトラッシュに置く。
-- 【起】《ゲーム１回》トゥルース《白×0》：対戦相手のシグニゾーンを２つまで指定し、このターンと次のターンの間、それらのシグニゾーンにあるシグニは能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_MEIKYU),tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasAbility() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if not (Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}")) then return end
    if tc:GetLevel()<=2 then Duel.SendToTrash(tc,REASON_EFFECT) else Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 지정한 존에 새로 나온 시그니도 잃는다(【出】도 발동하지 않는다, FAQ 1). 뒤에 얻게 하는 능력은 가진다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local zs=Duel.GetSigniZones(1-tp)
    local z1=Duel.SelectZone(tp,zs)
    if not z1 then return end
    local rest={}
    for _,z in ipairs(zs) do if z~=z1 then table.insert(rest,z) end end
    local z2=(#rest>0 and Duel.SelectYesNo(tp)) and Duel.SelectZone(tp,rest) or nil
    -- [の間] このターンと次のターンの間
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetTargetRange(0,LOCATION_SIGNI)
    e1:SetTarget(function(e2,x) local z=x:GetZone() return z~=nil and (z==z1 or z==z2) end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
