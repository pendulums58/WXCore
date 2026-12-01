-- WXDi-P02-004 Heaven’s　Door (ピース)
-- 【使用条件】あなたのトラッシュに＜天使＞のシグニが７種類以上ある
-- 対戦相手のシグニ１体を対象とし、それをトラッシュに置く。カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 종류는 이름으로 센다(FAQ 1)
  e1:SetCondition(function(e,tp)
    local names={}
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_TRASH,0,nil):Iter() do
      local dup=false
      for _,y in ipairs(names) do dup=dup or x:IsSameName(y) end
      if not dup then names[#names+1]=x end
    end
    return #names>=7
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 대상이 없어도 뽑는다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
    Duel.Draw(tp,2)
  end)
  c:RegisterEffect(e1)
end
