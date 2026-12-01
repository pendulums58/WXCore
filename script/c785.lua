-- WXDi-P03-030 VOGUE3　サンガ
-- 【チーム】＜DIAGRAM＞
-- 【チーム自】：あなたのアタックフェイズ開始時、あなたの場に青と緑と黒のシグニがある場合、【エナチャージ１】をし、その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
-- 【出】：【エナチャージ２】
-- 【起】《ゲーム１回》《緑×0》：あなたの＜DIAGRAM＞のレベル１のルリグ１体を対象とし、それをルリグデッキに戻す。（下のカードは場に残す）
local s,id=GetID()
s.team="DIAGRAM"
function s.initial_effect(c)
  -- 2색 시그니는 두 색 모두 센다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    if Duel.GetTurnPlayer()~=tp or not Duel.IsTeam(tp,s.team) then return false end
    local col=0
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do col=col|x:GetColor() end
    local need=COLOR_BLUE|COLOR_GREEN|COLOR_BLACK
    return col&need==need
  end)
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(aux.EnaChargeOp(2))
  c:RegisterEffect(e2)
  -- 맨 위 루리그만 대상(SPDi07-10 FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsTeam(s.team) and x:GetLevel()==1 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.ReturnLrig(tc) end
  end)
  c:RegisterEffect(e3)
end
