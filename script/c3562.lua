-- WX24-P3-074 幻水　ラッコ
-- 【出】手札から＜水獣＞のシグニを２枚まで捨てる：この方法で捨てたカード１枚につきカードを１枚引く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
-- （凍結されたシグニは次の自分のアップフェイズにアップしない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local f=aux.ClassFilter(0,RACE_SUIJU)
    if chk==0 then return Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    local g=Duel.SelectDiscard(tp,1,2,f)
    e:SetLabel(g:GetCount())
    Duel.SendToTrash(g,REASON_COST+REASON_DISCARD)
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,e:GetLabel()) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) Duel.Freeze(tc) end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
