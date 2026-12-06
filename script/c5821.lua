-- WXDi-P14-048 ドライ＝ハナレ//フェゾーネ
-- 【常】：対戦相手の【常】能力の効果によって、シグニのパワーは＋（プラス）されない。
-- 【自】：あなたのアタックフェイズ開始時、あなたのトラッシュにカードが１０枚以上ある場合、《黒》を支払ってもよい。そうした場合、ターン終了時まで、対戦相手のすべてのシグニのパワーを－3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대 【常】 능력이 직접 주는 ＋만 막는다. 내 효과의 －가 상대 【常】으로 ＋로 바뀐 것은 내 효과라 그대로(FAQ 1). 【チーム常】도(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_OPP_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetValue(3)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()>=10 end)
  e2:SetOperation(function(e,tp)
    if not Duel.CanPayEna(tp,"{B}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{B}") then return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do aux.AddPower(e,x,-3000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
