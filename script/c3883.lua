-- WX25-P1-014 永らえし冒険者　タウィル＝トレ
-- 【起】《ターン１回》《白》：対戦相手のシグニ１体を対象とし、あなたのトラッシュからそれぞれレベルの異なる＜天使＞のシグニ３枚を好きな順番でデッキの一番下に置く。そうした場合、それを手札に戻す。
-- 【起】《ゲーム１回》プライマル《白×0》：次の対戦相手のターン終了時まで、このルリグは「【常】：あなたがダメージを受ける場合、代わりに手札を１枚捨てるかあなたのエナゾーンからカードを１枚トラッシュに置いてもよい。そうした場合、このルリグはこの能力を失う。」を得る。
local s,id=GetID()
local function angels(tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_TRASH,0,nil) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetEnaCost("{W}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=angels(tp)
    local lv={}
    for x in g:Iter() do lv[x:GetLevel()]=true end
    local n=0
    for _ in pairs(lv) do n=n+1 end
    if n<3 then return end
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==3 and aux.DistinctLevels(sg) end)
    local sg=Duel.SelectCards(tp,g,3,3)
    if sg:GetCount()<3 then return end
    Duel.SendToDeckBottom(Duel.SelectOrder(tp,sg),false)
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- 【ランサー】의 크러시는 데미지가 아니라 막지 못한다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local lost=false
    -- [まで] 次の対戦相手のターン終了時まで 이 루리그가 얻는 【常】
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    g1:SetRange(LOCATION_LRIG)
    g1:SetTargetRange(1,0)
    g1:SetCondition(function() return not lost end)
    g1:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      local hand=Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil)
      local ena=Duel.GetMatchingGroup(nil,tp2,LOCATION_ENA,0,nil)
      if chk==0 then return hand:GetCount()>0 or ena:GetCount()>0 end
      if hand:GetCount()>0 and (ena:GetCount()==0 or Duel.SelectOption(tp2,aux.STR.DISCARD1,aux.STR.TO_ENA)==0) then
        Duel.SendToTrash(Duel.SelectDiscard(tp2,1,1),REASON_COST+REASON_DISCARD)
      else
        Duel.SendToTrash(Duel.SelectCards(tp2,ena,1,1),REASON_COST)
      end
      lost=true
    end)
    g1:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(g1)
  end)
  c:RegisterEffect(e2)
end
