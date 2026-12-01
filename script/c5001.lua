-- WXDi-P02-031 ムジカ／／ドルフィン
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュからそれぞれ共通する色を持たず無色ではないシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 덱이 0장이 돼도 끝까지 처리한다(FAQ 1). 2장을 다 대상으로 해야 한다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,2)
    if top:GetCount()>0 then Duel.SendToTrash(top,REASON_EFFECT) end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetColor()~=0 end,tp,LOCATION_TRASH,0,nil)
    local ok=false
    for x in g:Iter() do
      for y in g:Iter() do ok=ok or x~=y and x:GetColor()&y:GetColor()==0 end
    end
    if not ok then return end
    Duel.SetSelectCheck(function(sg)
      local a,b=sg[1],sg[2]
      return sg:GetCount()<2 or a:GetColor()&b:GetColor()==0
    end)
    local tg=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()~=0 end,tp,LOCATION_TRASH,0,2,2,nil)
    if tg:GetCount()>0 then Duel.SendToHand(tg) end
  end)
  c:RegisterEffect(e1)
end
