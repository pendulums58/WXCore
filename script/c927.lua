-- SPDi43-04 デウス・スリーNEO
-- 【起】《黒×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする。
-- 【起】《ゲーム１回》バーテックス　ルリグデッキからアーツ１枚をルリグトラッシュに置く：あなたのトラッシュから《ガードアイコン》を持たないカードを３枚まで対象とし、それらを手札に加える。このターン、あなたの効果によって対戦相手のシグニのパワーが－（マイナス）される場合、代わりに２倍－（マイナス）される。
local s,id=GetID()
function s.initial_effect(c)
  c:RegisterEffect(s.SoulFromUnder(c,aux.Ability(id,0)))
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(s.ArtsCost)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
    -- [の間] 「このターン」
    local d=Effect.CreateEffect(e:GetHandler())
    d:SetType(EFFECT_TYPE_FIELD)
    d:SetCode(EFFECT_DOUBLE_MINUS)
    d:SetValue(1)  -- 시그니가 아닌 내 효과도
    d:SetTargetRange(1,0)
    d:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(d,tp)
  end)
  c:RegisterEffect(e2)
end
function s.IsLrigCard(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
-- 「【起】《×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする」. 1체에 2장 이상은 붙일 수 없다(FAQ 1)
function s.SoulFromUnder(c,desc)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(desc)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e) return e:GetHandler():GetUnderGroup():Filter(s.IsLrigCard,nil):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.IsExistingTarget(function(x) return x:IsSigni() and not x:GetSoul() end,tp,LOCATION_SZONE,0,1,nil) end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:GetSoul() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local u=e:GetHandler():GetUnderGroup():Filter(s.IsLrigCard,nil)
    if tc and tc:IsRelateToEffect(e) and u:GetCount()>0 then Duel.Soul(Duel.SelectCards(tp,u,1,1):GetFirst(),tc) end
  end)
  return e1
end
-- 「ルリグデッキからアーツ１枚をルリグトラッシュに置く」
function s.ArtsCost(e,tp,eg,ep,ev,re,r,rp,chk)
  local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LDECK,0,nil)
  if chk==0 then return g:GetCount()>0 end
  Duel.SendToLrigTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
end
