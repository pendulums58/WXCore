-- WX25-P3-010 アンノウン・サプライズ
-- あなたのトラッシュにあるカードの枚数が対戦相手より３枚以上多いかぎり、このアーツの使用コストは《黒×2》減る。（使用コストはその増減が決まった後で支払う）
-- あなたのトラッシュからシグニを１枚まで対象とし、それを手札に加える。あなたのトラッシュから【ライフバースト】を持たないカード１枚を対象とし、それをライフクロスに加える。
local s,id=GetID()
local function trash(p) return Duel.GetMatchingGroup(nil,p,LOCATION_TRASH,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base) if trash(tp)>=trash(1-tp)+3 then return Duel.ReduceCost(base,"{B}",2) end return base end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local a=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
    Duel.SelectTarget(tp,function(x) return x~=a and not x:IsLifeBurst() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local first=true
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:IsSigni() and first and Duel.GetTargets():GetCount()==2 then Duel.SendToHand(x,REASON_EFFECT)
        elseif not x:IsLifeBurst() then Duel.SendToLife(x,REASON_EFFECT) end
      end
      first=false
    end
  end)
  c:RegisterEffect(e1)
end
