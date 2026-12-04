-- WXDi-P08-003 ウルトラスーパーヒーローズ (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたの場に白のルリグがいる場合、あなたのデッキの上からカードを５枚見る。その中からカードを２枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
-- その後、あなたの場に赤のルリグがいる場合、対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- その後、あなたの場に黒のルリグがいる場合、対戦相手のデッキの上からカードを１０枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 위에서부터 차례로(FAQ 2)
  e1:SetOperation(function(e,tp)
    if s.LrigColor(tp,COLOR_WHITE) then s.LookTake(tp,5,nil,0,2) end
    if s.LrigColor(tp,COLOR_RED) then
      local lim=aux.BanishPowerLimit(e,12000)
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    end
    if s.LrigColor(tp,COLOR_BLACK) then
      local g=Duel.GetDecktopGroup(1-tp,10)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
-- 「デッキの上からカードをｎ枚見る。その中から…を（ｍ枚まで）手札に加え、残りを好きな順番でデッキの一番下に置く」. min은 고를 수 있으면 반드시
function s.LookTake(tp,n,filter,min,max)
  local g=Duel.GetDecktopGroup(tp,n)
  local k=math.min(min,g:Filter(filter or function() return true end,nil):GetCount())
  local got,rest=aux.ExcavateToHand(tp,n,filter,k,max,true)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  return got
end
-- 「あなたの場に…色のルリグがいる場合」
function s.LrigColor(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
