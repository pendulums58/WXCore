-- WXDi-P04-013 デウス・スリー
-- 【常】：あなたのターンの間、【ソウル】が付いているあなたのシグニの正面のシグニのパワーを－2000する。
-- 【起】《黒×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする。
-- 【起】《ゲーム１回》エクシード３：あなたのトラッシュから《ガードアイコン》を持たないシグニを３枚まで対象とし、あなたのルリグデッキにあるピース１枚をゲームから除外する。そうした場合、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetTarget(function(e,x)
    local f=x:GetFrontCard()
    return x:IsSigni() and f~=nil and f:GetControler()==e:GetHandlerPlayer() and f:GetSoul()~=nil
  end)
  e1:SetValue(-2000)
  c:RegisterEffect(e1)
  c:RegisterEffect(s.SoulFromUnder(c,aux.Ability(id,1)))
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetExceedCost(3)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e3:SetOperation(function(e,tp)
    if not s.ExcludePiece(tp) then return end
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e3)
end
function s.IsLrigCard(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
-- 「【起】《×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする」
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
-- 「あなたのルリグデッキにあるピース１枚をゲームから除外する。そうした場合」: 했으면 true
function s.ExcludePiece(tp)
  local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_PIECE) end,tp,LOCATION_LDECK,0,nil)
  if g:GetCount()==0 then return false end
  return Duel.Exclude(Duel.SelectCards(tp,g,1,1))>0
end
