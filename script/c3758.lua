-- WX25-CP1-049 羽沼マコト
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンから＜ブルアカ＞のカード２枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、すべてのシグニのパワーを場にあるシグニ１体につき－1000する。（お互いのシグニ）
-- 【起】《ターン１回》デッキの上からカードを３枚トラッシュに置く：ターン終了時まで、あなたの他のすべての＜ブルアカ＞のシグニのパワーを＋3000する。
-- 【絆出】《黒》：あなたのトラッシュからレベル２以下の黒のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function ena_pay(tp,n)
  local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
  if g:GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT)==n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if not ena_pay(tp,2) then return end
    -- [まで] ターン終了時まで. 처리할 때의 양쪽 시그니 수로 값이 정해진다(FAQ 1)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,nil)
    local n=g:GetCount()
    for x in g:Iter() do aux.AddPower(e,x,-1000*n) end
  end)
  c:RegisterEffect(e1)
  -- 덱이 2장 이하면 쓸 수 없다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetDecktopGroup(tp,3)
    if chk==0 then return g:GetCount()==3 end
    Duel.SendToTrash(g,REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_SZONE,0,e:GetHandler()):Iter() do aux.AddPower(e,x,3000) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetEnaCost("{B}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,2) and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
