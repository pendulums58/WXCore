-- WX25-CP1-068 空井サキ
-- 【出】《青》手札から＜ブルアカ＞のカードを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
-- 【絆自】：あなたのアタックフェイズ開始時、手札を１枚捨ててもよい。そうした場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
-- ライフバースト：カードを３枚引き、手札を１枚捨てる。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{U}")
  e1:SetCost(aux.DiscardCost(1,ba))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp end))
  eb:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)==0 then return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil),1,1)
    if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(eb)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e3)
end
