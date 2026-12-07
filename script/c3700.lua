-- WX25-CD1-18 久田イズナ
-- 【出】手札から＜ブルアカ＞のカードを１枚エナゾーンに置く：あなたのエナゾーンから＜ブルアカ＞のカード１枚を対象とし、それを手札に加える。
-- 【起】エナゾーンから＜ブルアカ＞のカード２枚をトラッシュに置く：ターン終了時まで、このシグニは「【常】：このシグニは正面のシグニのパワーが12000以上であるかぎり、【アサシン】を得る。」を得る。（【アサシン】を持つシグニがアタックすると正面のシグニとバトルをせず対戦相手にダメージを与える）
-- 【絆起】《緑×0》：あなたのエナゾーンからこのカードを場に出す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function hand_to_ena(e,tp,eg,ep,ev,re,r,rp,chk)
  if chk==0 then return Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()>0 end
  Duel.SendToEna(Duel.SelectCards(tp,Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil),1,1),REASON_COST)
end
function s.initial_effect(c)
  -- 코스트로 에나에 놓은 카드도 대상이 된다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(hand_to_ena)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,ba,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.EnaTrashCost(2,ba))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで 얻는 【常】([の間] 정면 시그니의 파워)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetRange(LOCATION_SIGNI)
    e1:SetCondition(function(e2)
      local f=e2:GetHandler():GetFrontCard()
      return f~=nil and f:GetPower()>=12000
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_ENA)
  e3:SetCondition(aux.BondCon(function(e,tp) return Duel.CanPutAll(Group.CreateGroup(e:GetHandler()),tp) end))
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_ENA) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e3)
end
