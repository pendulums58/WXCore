-- WX25-P2-052 羅星闘姫　ミルキィウェイ
-- 【自】：このシグニがアタックしたとき、あなたの場に《明星の使者　サシェ・モティエ》がいる場合、パワーがこのシグニのパワーの半分以下の対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- 【起】《ターン１回》エナゾーンから＜宇宙＞のシグニ２枚をトラッシュに置く：次の対戦相手のターン終了時まで、このシグニのパワーは＋10000され、このシグニは「【常】：あなたの効果１つによってこのシグニを参照する場合、レゾナとしても扱う。」を得る。
local s,id=GetID()
local function sashe(tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3987) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if not sashe(tp) then return end
    local half=e:GetHandler():GetPower()//2
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=half end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if sashe(tp) and tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 효과가 볼 때만 레조나. 장을 떠나는 룰·출현 조건은 보통 시그니(FAQ 1·2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCost(aux.EnaTrashCost(2,aux.ClassFilter(0,RACE_UCHU)))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(10000)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    h:RegisterEffect(e1)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_TREAT_RESONA)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
