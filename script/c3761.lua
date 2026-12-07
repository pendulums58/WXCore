-- WX25-CP1-052 若葉ヒナタ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー3000以下のシグニ１体を対象とし、手札から＜ブルアカ＞のカードを１枚捨ててもよい。そうした場合、それを手札に戻す。
-- 【絆常】《相手ターン》：【シャドウ（レベル２以下）】
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function hand_pay(tp,n)
  if Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectDiscard(tp,n,n,ba),REASON_EFFECT+REASON_DISCARD)==n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=3000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and hand_pay(tp,1) and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】《相手ターン》: 레벨 2 이하의 루리그·시그니, 레벨 2 이하 시그니 카드의 라이프 버스트(WX25-CP1-050 FAQ 2)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_SHADOW)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  eb:SetValue(function(e,x) return x~=nil and x:GetLevel()<=2 end)
  c:RegisterEffect(eb)
end
