-- WXDi-CP02-068 古関ウイ
-- 【自】《ターン１回》：あなたのターンの間、あなたの効果によって対戦相手のシグニ１体が手札に戻るかトラッシュに置かれたとき、あなたのデッキの一番上を公開する。そのカードが＜ブルアカ＞の場合、【エナチャージ１】をする。
-- 【絆常】：対戦相手のターンの間、このシグニは【シャドウ（レベル２以下）】を得る。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local used_turn=-1
  local function cond(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetTurnPlayer()~=tp or rp~=tp or r&REASON_EFFECT==0 then return false end
    if used_turn==Duel.GetTurnCount() then return false end
    return eg:Filter(function(x) return x:IsSigni() and x:IsPreviousLocation(LOCATION_SZONE) and x:GetPreviousControler()~=tp end,nil):GetCount()>0
  end
  local function op(e,tp)
    if used_turn==Duel.GetTurnCount() then return end
    used_turn=Duel.GetTurnCount()
    local top=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not top then return end
    Duel.RevealCards(top)
    if ba(top) then Duel.EnaCharge(tp,1) end
  end
  for _,evcode in ipairs{EVENT_TO_HAND,EVENT_TO_TRASH} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(evcode)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(cond)
    e1:SetOperation(op)
    c:RegisterEffect(e1)
  end
  -- [の間] 【絆常】 【シャドウ（レベル２以下）】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  e2:SetValue(function(e,from) return (from:IsSigni() or from:IsType(TYPE_LRIG)) and from:GetLevel()<=2 end)
  c:RegisterEffect(e2)
end
