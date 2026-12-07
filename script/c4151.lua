-- WX25-P3-084 羅菌　アクチノ
-- 【出】手札から＜微菌＞のシグニを２枚まで捨てる：この方法で捨てたカード１枚につきカードを１枚引く。
-- 【自】：あなたの＜微菌＞のシグニの【出】【起】能力のコストとしてこのカードが捨てられたとき、あなたのエナゾーンから＜微菌＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、カードを１枚引く。
local s,id=GetID()
-- 「あなたの＜微菌＞のシグニの【出】【起】能力のコストとしてこのカードが捨てられたとき」: 그 능력을 처리한 뒤 발동(WX25-P3-071 FAQ 1)
local function cost_discarded(e,tp,eg,ep,ev,re,r,rp)
  if rp~=tp or r&REASON_DISCARD==0 or r&REASON_COST==0 or not re or not e:GetHandler():IsPreviousLocation(LOCATION_HAND) then return false end
  local src=re:GetHandler()
  return src~=nil and src:IsSigni() and src:IsClass(0,RACE_BIKIN) and re:IsAbilityType(ABILITY_ON_PLAY+ABILITY_IGNITION)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.SelectDiscard(tp,0,2,aux.ClassFilter(0,RACE_BIKIN))
    e:SetLabel(g:GetCount())
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_COST+REASON_DISCARD) end
  end)
  e1:SetOperation(function(e,tp) if e:GetLabel()>0 then Duel.Draw(tp,e:GetLabel()) end end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetCondition(cost_discarded)
  e2:SetOperation(function(e,tp)
    local ena=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_BIKIN),tp,LOCATION_ENA,0,nil)
    if ena:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_EFFECT)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
