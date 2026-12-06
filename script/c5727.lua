-- WXDi-P13-034 イオナ・エイボン
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュからそれぞれ共通する色を持たず無色ではないシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    -- 무색이 아니고 서로 같은 색을 갖지 않는 시그니 2장
    Duel.SetSelectCheck(function(sg)
      if sg:GetCount()<2 then return sg:GetCount()==0 end
      local bits,ok=0,true
      for x in sg:Iter() do
        if bits&x:GetColor()~=0 then ok=false end
        bits=bits|x:GetColor()
      end
      return ok
    end)
    local t=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()~=0 end,tp,LOCATION_TRASH,0,2,2,nil)
    t=t:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if t:GetCount()>0 then Duel.SendToHand(t) end
  end)
  c:RegisterEffect(e1)
end
