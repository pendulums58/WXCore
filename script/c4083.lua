-- WX25-P3-002 スパークル・ワールド
-- あなたのライフクロスの枚数が対戦相手より多いかぎり、このアーツの使用コストは《白×2》減る。
-- 対戦相手のルリグ１体と対戦相手のシグニ１体を対象とし、ターン終了時まで、それらは「【常】：アタックできない。」を得る。
local s,id=GetID()
local function life(p) return Duel.GetLifetopGroup(p,99):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base) if life(tp)>life(1-tp) then return Duel.ReduceCost(base,"{W}",2) end return base end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
