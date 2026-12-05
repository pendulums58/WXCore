-- WXDi-P09-066 中罠　あや//メモリア
-- 【起】《ターン１回》《青×0》：あなたの手札を１枚ルリグゾーンに裏向きで置く。次の対戦相手のターン終了時まで、あなたは「【起】《メインフェイズアイコン》《アタックフェイズアイコン》《青×0》：この方法で置いたカードをルリグゾーンから手札に加える。」を得る。次の対戦相手のターン終了時、そのカードを手札に加える。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：カードを１枚引く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 뒷면 카드는 주인만 본다(FAQ 4). 이 시그니가 장을 떠나도 그대로(FAQ 3).
  -- 「あなたは…を得る」 【起】는 그 뒷면 카드에 붙여 쓴다(그 카드가 루리그 존에 있는 동안만 쓸 수 있다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),1,1):GetFirst()
    if not x or Duel.PutLrigFaceDown(x)==0 then return end
    local fid=x:GetFieldID()
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    -- [まで] 次の対戦相手のターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Ability(id,0))
    g:SetRange(LOCATION_LRIG_FACEDOWN)
    g:SetTiming(TIMING_MAIN+TIMING_ATTACK)
    g:SetOperation(function(e2)
      local y=e2:GetHandler()
      if y:IsLocation(LOCATION_LRIG_FACEDOWN) then Duel.SendToHand(y) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,n)
    x:GrantEffect(g)
    -- 그때 남아 있으면 패에. 꺼낸 뒤의 카드는 다른 카드다(FAQ 2)
    local now=Duel.GetTurnCount()
    local e3=Effect.CreateEffect(e:GetHandler())
    e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e3:SetCode(EVENT_TURN_END)
    e3:SetCountLimit(1)
    e3:SetCondition(function() return Duel.GetTurnPlayer()~=tp and Duel.GetTurnCount()>now end)
    e3:SetOperation(function()
      if x:IsLocation(LOCATION_LRIG_FACEDOWN) and x:GetFieldID()==fid then Duel.SendToHand(x) end
    end)
    e3:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e3,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e3)
end
