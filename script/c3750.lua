-- WX25-CP1-041 天童アリス(メイド)
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、手札から＜ブルアカ＞のカードを２枚捨て《青》を支払ってもよい。そうした場合、それをデッキの一番下に置く。
-- 【絆自】：あなたのアタックフェイズ開始時、あなたの場に＜ブルアカ＞のシグニが３種類以上ある場合、カードを１枚引く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に＜ブルアカ＞のシグニが３種類以上ある」: 카드명이 다른 것(FAQ 1)
local function ba_kinds(tp)
  local seen={}
  for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_SZONE,0,nil):Iter() do
    local dup=false
    for _,y in ipairs(seen) do if x:IsSameName(y) then dup=true break end end
    if not dup then seen[#seen+1]=x end
  end
  return #seen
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
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()<2
      or not Duel.CanPayEna(tp,"{U}") or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,2,2,ba),REASON_EFFECT+REASON_DISCARD)==2 and Duel.PayEna(tp,"{U}") and tc:IsRelateToEffect(e) then
      Duel.SendToDeckBottom(Group.CreateGroup(tc),false)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp and ba_kinds(tp)>=3 end))
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e3)
end
