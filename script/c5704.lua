-- WXDi-P13-009 散散　緑姫
-- 【常】：あなたの中央のシグニゾーンにある《ディソナアイコン》のシグニのパワーを＋5000する。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《ディソナアイコン》のシグニが２体以上ある場合、【エナチャージ１】をし、その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
-- 【起】エクシード４：次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋10000する。（この能力の使用後に場に出たシグニはこの効果の影響を受けない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) and x:IsInZone("signi_center") end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()>=2
  end)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetOperation(function(e,tp)
    -- [まで] 次の対戦相手のターン終了時まで. 지금 장에 있는 시그니만
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    for tc in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
      aux.AddPower(e,tc,10000):SetReset(RESET_PHASE+PHASE_END,n)
    end
  end)
  c:RegisterEffect(e3)
end
