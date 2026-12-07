-- WX25-CP1-042 尾刃カンナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、対戦相手は手札を１枚捨てる。
-- 【自】《ターン１回》：あなたのルリグアタックステップ開始時、このターンにあなたの青の＜ブルアカ＞のシグニがクラッシュした対戦相手のライフクロス１枚につき対戦相手は手札を１枚捨てる。
-- 【絆出】手札から＜ブルアカ＞のカードを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場にあるすべてのシグニが＜ブルアカ＞の場合」: 이 시그니 혼자여도 된다(FAQ 1)
local function all_ba(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 end
-- 크러시한 그때 그 카드가 내 청 ＜ブルアカ＞ 시그니였던 것(Duel.GetCrushLog)
local function blue_ba_crushes(tp)
  local n=0
  for _,r in ipairs(Duel.GetCrushLog(1-tp)) do
    local cls=r.all_class
    for _,code in ipairs(r.classes) do cls=cls or code&0xFFFF==RACE_BLUEARCHIVE end
    if r.controller==tp and r.type&TYPE_SIGNI~=0 and r.color&COLOR_BLUE~=0 and cls then n=n+1 end
  end
  return n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and all_ba(tp) end)
  e1:SetOperation(function(e,tp)
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_LRIG_ATTACK_STEP)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and blue_ba_crushes(tp)>0 end)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,blue_ba_crushes(tp)) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetCost(aux.DiscardCost(1,ba))
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
end
