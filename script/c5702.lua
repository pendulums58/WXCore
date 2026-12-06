-- WXDi-P13-007 王手の一歩　ヒラナ
-- 【出】：カードを１枚引き【エナチャージ１】をする。
-- 【起】《ターン１回》エナゾーンから《ディソナアイコン》のカード２枚をトラッシュに置く：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】エクシード４：手札をすべて捨てる。この方法で捨てた《ディソナアイコン》のカード１枚につき対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。このターン、次にこのルリグがアタックしたとき、そのアタックの間、対戦相手は【ガード】ができない。
local s,id=GetID()
function s.enacost(n)
  return function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>=n end
    Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_COST)
  end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCost(s.enacost(2))
  e2:SetTarget(aux.BanishPowerTarget(10000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  -- 패가 0장이어도 뒷부분은 처리한다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local n=h:Filter(function(x) return x:IsSetCard(SET_DISSONA) end,nil):GetCount()
    if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
    for _=1,n do
      local ena=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
      if ena:GetCount()==0 then break end
      Duel.SendToTrash(Duel.SelectCards(1-tp,ena,1,1),REASON_EFFECT)
    end
    -- [まで] 이 턴, 이 루리그의 다음 어택 한 번
    local lrig=e:GetHandler()
    local e1=Effect.CreateEffect(lrig)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2,eg) return eg:GetFirst()==lrig end)
    e1:SetOperation(function()
      local e4=Effect.CreateEffect(lrig)
      e4:SetType(EFFECT_TYPE_FIELD)
      e4:SetCode(EFFECT_CANNOT_GUARD)
      e4:SetTargetRange(0,1)
      e4:SetReset(RESET_ATTACK)
      Duel.RegisterEffect(e4,tp)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
