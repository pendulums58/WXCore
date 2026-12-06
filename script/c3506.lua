-- WX24-P3-004 不敗炎話
-- このアーツを使用する際、あなたのライフクロス１枚をトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《赤×3》減る。
-- 《リコレクトアイコン》［４枚以上］このターン、あなたはゲームに敗北しない。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local life=nil
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetMinCost(function(e,tp,base) return Duel.GetLifetopGroup(tp,1):GetCount()>0 and Duel.ReduceCost(base,"{R}",3) or base end)
  e1:SetDeclare(function(e,tp)
    life=nil
    local base=Duel.GetUseCost()
    local l=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil)
    if l:GetCount()>0 and (not Duel.CanPayEna(tp,base) or Duel.SelectYesNo(tp)) then
      life=Duel.SelectCards(tp,l,1,1):GetFirst()
      Duel.SetUseCost(Duel.ReduceCost(base,"{R}",3))
    end
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if life then Duel.SendToTrash(life,REASON_COST) end
  end)
  -- 데미지는 받는다(FAQ 2)
  e1:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_LOSE)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
