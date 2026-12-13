-- WXDi-P09-009 ナナシ　其ノ参ノ踊
-- 【常】：あなたのアタックフェイズの間、対戦相手の感染状態のシグニのパワーを－3000する。
-- 【出】：対戦相手のシグニゾーン１つに【ウィルス】１つを置く。
-- 【起】《ゲーム１回》《黒×0》：このターン終了時、あなたのすべてのシグニを裏向きにする。次の対戦相手のアタックフェイズ開始時、この方法で裏向きにしたシグニを、同じ場所にシグニがない場合、表向きにする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsInfected() end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() and Duel.GetPhase()==PHASE_ATTACK end)
  e1:SetValue(-3000)
  c:RegisterEffect(e1)
  -- 이미 【ウィルス】가 있는 존도 고를 수 있다
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local z=Duel.SelectZone(tp,Duel.GetSigniZones(1-tp))
    if z then Duel.PlaceVirus(z) end
  end)
  c:RegisterEffect(e2)
  -- 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다). 붙은 카드는 룰 처리로 치운다(FAQ 5)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local now=Duel.GetTurnCount()
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      local downs=Group.CreateGroup()
      for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
        if Duel.SetLayer(x,LAYER_FACEDOWN,tp,x:GetZone()) then downs:AddCard(x) end
      end
      if downs:GetCount()==0 then return end
      -- 상대 쪽 「アタックフェイズ開始時」가 먼저(FAQ 4). 같은 존에 시그니가 있으면 게임 끝까지 뒷면(FAQ 3)
      local e2=Effect.CreateEffect(h)
      e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
      e2:SetCountLimit(1)
      e2:SetCondition(function() return Duel.GetTurnPlayer()~=tp and Duel.GetTurnCount()>now end)
      e2:SetOperation(function()
        for x in downs:Iter() do
          if x:IsLocation(LOCATION_FACEDOWN) then Duel.OpenLayer(x) end
        end
      end)
      e2:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(e2,tp)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
