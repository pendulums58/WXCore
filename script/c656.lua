-- WX24-P4-103 ツヴァイ＝ベロド
-- 【出】アップ状態のルリグを好きな数ダウンする：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法でダウンしたルリグのレベルの合計１につき－1000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    local n=0
    for x in Duel.SelectCards(tp,g,0,g:GetCount()):Iter() do
      Duel.Down(x,REASON_COST)
      n=n+x:GetLevel()
    end
    e:SetLabel(n)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and e:GetLabel()>0 then aux.AddPower(e,tc,-1000*e:GetLabel()) end
  end)
  c:RegisterEffect(e1)
end
