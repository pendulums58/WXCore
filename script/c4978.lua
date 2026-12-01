-- WXDi-P02-003 蒼黒GAIA (ピース)
-- 【使用条件】あなたの場に青と黒のルリグがいる
-- 対戦相手の手札を２枚見ないで選び、捨てさせる。その後、あなたのトラッシュから《ガードアイコン》を持たないシグニを、レベルの合計がこの方法で捨てられたシグニのレベルの合計と等しくなるように２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_BLUE) and s.has(tp,COLOR_BLACK) end)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    local g=Duel.SelectCards(tp,h,math.min(2,h:GetCount()),2)
    Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
    -- 스펠은 레벨이 없다: 둘 다 스펠이면 0장(FAQ 1·2)
    local sum=0
    for x in g:Iter() do
      if x:IsSigni() and x:IsLocation(LOCATION_TRASH) then sum=sum+x:GetLevel() end
    end
    if sum==0 then return end
    local f=function(x) return x:IsSigni() and not x:HasGuardIcon() end
    Duel.SetSelectCheck(function(sg)
      local t=0
      for x in sg:Iter() do t=t+x:GetLevel() end
      return sg:GetCount()==0 or t==sum
    end)
    local tg=Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,0,2,nil)
    if tg:GetCount()>0 then Duel.SendToHand(tg) end
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
