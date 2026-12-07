-- WX25-P1-110 グレイブ・アピアー
-- このスペルを使用する際、あなたのレベル２以下の＜古代兵器＞のシグニ１体を場からトラッシュに置いてもよい。そうした場合、このスペルの使用コストは《黒×1》減る。
-- あなたのトラッシュから＜古代兵器＞のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local discard=nil
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  local function cand(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KODAIHEIKI) and x:GetLevel()<=2 end,tp,LOCATION_SIGNI,0,nil) end
  e1:SetMinCost(function(e,tp,base) return cand(tp):GetCount()>0 and Duel.ReduceCost(base,"{B}",1) or base end)
  -- 「使用する際、…置いてもよい。そうした場合、使用コストは《黒×1》減る」
  e1:SetDeclare(function(e,tp)
    discard=nil
    local base,g=Duel.GetUseCost(),cand(tp)
    if g:GetCount()>0 and (not Duel.CanPayEna(tp,base) or Duel.SelectYesNo(tp)) then
      discard=Duel.SelectCards(tp,g,1,1):GetFirst()
      Duel.SetUseCost(Duel.ReduceCost(base,"{B}",1))
    end
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if discard then Duel.SendToTrash(discard,REASON_COST) end
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KODAIHEIKI),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(lb)
end
