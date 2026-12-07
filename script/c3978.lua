-- WX25-P2-003 走行車炎
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】：対戦相手のライフバーストが発動したとき、対戦相手のエナゾーンからカード１枚を対象とし、それをトラッシュに置く。
-- 【起】《ターン１回》ライフクロス１枚をクラッシュする：対戦相手のシグニ１体を対象とし、それをバニッシュする。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】. 라이프 버스트를 처리한 뒤 에나에 놓인 그 카드도 고를 수 있다(FAQ 1)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_LIFEBURST)
    e1:SetCondition(function(e2,tp2,eg,ep) return ep~=tp2 end)
    e1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,nil,tp2,0,LOCATION_ENA,1,1,nil)
    end)
    e1:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then Duel.SendToTrash(tc,REASON_EFFECT) end
    end)
    Duel.RegisterEffect(e1,tp)
    -- 【起】는 센터 루리그에 준다. 코스트로 크러시한 라이프 버스트는 이 능력을 처리한 뒤(FAQ 2)
    -- 근사: 플레이어가 아니라 루리그가 가진 능력이라 【シャドウ（色）】에 막힐 수 있다(FAQ 3은 막히지 않는다)
    local used=-1
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Ability(id,1))
    g:SetRange(LOCATION_LRIG)
    g:SetCondition(function() return used~=Duel.GetTurnCount() end)
    g:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return Duel.GetLifetopGroup(tp2,1):GetCount()>0 end
      used=Duel.GetTurnCount()
      Duel.Crush(tp2,1)
    end)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(aux.BanishOp)
    aux.GameCenterGrant(e,tp,g)
  end)
  c:RegisterEffect(e1)
end
