-- WXDi-P09-008 ママ♥３　MODE慈愛
-- 【起】《ターン１回》エナゾーンからそれぞれレベルの異なるシグニ３枚をトラッシュに置く：対戦相手のレベル３以上のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》《緑×0》：次の対戦相手のターンの間、あなたが最初にダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- 자기 에나만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
    if chk==0 then
      local lv,n={},0
      for x in g:Iter() do for _,l in ipairs(aux.AnyLevels(x)) do if not lv[l] then lv[l]=true n=n+1 end end end
      return n>=3
    end
    Duel.SetSelectCheck(aux.DistinctLevels)
    Duel.SendToTrash(Duel.SelectCards(tp,g,3,3),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- [の間] 次の対戦相手のターンの間. 【ダブルクラッシュ】여도 0장(FAQ 2)
    local now=Duel.GetTurnCount()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetCondition(function() return Duel.GetTurnPlayer()~=tp and Duel.GetTurnCount()>now end)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
