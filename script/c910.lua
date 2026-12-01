-- WXDi-P03-058 紅天　イーリス
-- 【自】：このシグニがアタックしたとき、あなたの場に＜天使＞のシグニが３種類以上ある場合、対戦相手のパワー8000以下のシグニ１体を対象とし、手札から＜天使＞のシグニを１枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 종류는 이름으로 센다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    local names={}
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_SZONE,0,nil):Iter() do
      local dup=false
      for _,y in ipairs(names) do dup=dup or x:IsSameName(y) end
      if not dup then names[#names+1]=x end
    end
    return #names>=3
  end)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local f=aux.ClassFilter(0,RACE_TENSHI)
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,f),REASON_EFFECT+REASON_DISCARD)>0 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
