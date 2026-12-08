-- WX26-P1-005 ラブリー・ボンバー
-- ベット―《コインアイコン》《コインアイコン》《コインアイコン》 / あなたがベットしていた場合、このアーツの使用コストは《無×1》減る。
-- レベルの合計が６以下になるように対戦相手のシグニを好きな数対象とし、それらをデッキの一番下に置く。この方法でデッキの一番下に置いたカード１枚につき対戦相手はカードを１枚引く。（置く順番は対戦相手が決める）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetBet(3)
  e1:SetBetCost("{U}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetSelectCheck(function(sg)
      local sum=0
      for x in sg:Iter() do sum=sum+x:GetLevel() end
      return sum<=6
    end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsLocation(LOCATION_SZONE) end,nil)
    if g:GetCount()==0 then return end
    local ord=Duel.SelectOrder(1-tp,g)
    Duel.SendToDeckBottom(ord,false)
    -- FAQ 1: 実際にデッキの下に置かれた枚数を参照（クラフト除外は数えない）
    local n=ord:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil):GetCount()
    if n>0 then Duel.Draw(1-tp,n) end
  end)
  c:RegisterEffect(e1)
end
