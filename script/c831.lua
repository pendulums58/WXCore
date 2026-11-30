-- WXDi-P01-001 GO TO the TOP! (ピース)
-- 【使用条件】あなたの場に白と赤のルリグがいる
-- あなたのデッキからシグニ１枚を探して公開し手札に加え、デッキをシャッフルする。対戦相手のセンタールリグがレベル３以上の場合、対戦相手は自分のエナゾーンからカード３枚を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_WHITE) and s.has(tp,COLOR_RED) end)
  e1:SetOperation(function(e,tp)
    aux.SearchToHand(tp,Card.IsSigni,1)
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if lc and lc:GetLevel()>=3 then
      local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
      local n=math.min(3,g:GetCount())
      if n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,n,n),REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
