-- WX25-P3-050 エビディバ!!!!! (ピース)
-- 【使用条件】【チーム】いずれかのチーム
-- あなたの場にいる白のルリグ１体につき【ルリグバリア】１つを得る。
-- あなたの場にいる赤のルリグ１体につき対戦相手のシグニを２体まで対象とし、それらのパワーの合計が12000以下の場合、それらをバニッシュする。
-- あなたの場にいる青のルリグ１体につきカードを３枚引く。
-- あなたの場にいる緑のルリグ１体につき【エナチャージ３】をする。
-- あなたの場にいる黒のルリグ１体につき対戦相手のデッキの上からカードを１０枚トラッシュに置く。
local s,id=GetID()
local function count(tp,col) return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount() end
function s.initial_effect(c)
  -- 3체가 같은 팀(FAQ 1). 위에서부터 차례로(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return Duel.SameTeam(tp) end)
  e1:SetOperation(function(e,tp)
    local w=count(tp,COLOR_WHITE)
    if w>0 then Duel.GainBarrier(tp,1,w) end
    for i=1,count(tp,COLOR_RED) do
      local g=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
      local sum=0
      for x in g:Iter() do sum=sum+x:GetPower() end
      if g:GetCount()>0 and sum<=12000 then Duel.Banish(g) end
    end
    for i=1,count(tp,COLOR_BLUE) do Duel.Draw(tp,3) end
    for i=1,count(tp,COLOR_GREEN) do Duel.EnaCharge(tp,3) end
    for i=1,count(tp,COLOR_BLACK) do Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,10),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
