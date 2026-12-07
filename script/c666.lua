-- WX25-P2-114 幻蟲　ユスリカ
-- 【自】：このシグニがアタックしたとき、あなたのアップ状態のルリグを好きな数ダウンする。対戦相手のデッキの上からこの方法でダウンしたルリグのレベルの合計に１を加えた枚数のカードをトラッシュに置く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 0체여도 1장(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local ups=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    local n=1
    for l in Duel.SelectCards(tp,ups,0,ups:GetCount()):Iter() do
      Duel.Down(l)
      if l:IsDown() then n=n+l:GetLevel() end
    end
    Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,n),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(e2)
end
