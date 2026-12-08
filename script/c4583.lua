-- WXDi-CP02-036 角楯カリン(バニーガール)
-- 【出】《無》《無》《無》《無》《無》《無》：対戦相手のすべてのシグニをデッキの一番下に置く。（置く順番は対戦相手が決める）
-- 【絆出】手札から＜ブルアカ＞のカードを１枚捨てる：カードを２枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}{C}{C}{C}{C}{C}")
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(1-tp,g),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetCost(aux.DiscardCost(1,ba))
  e2:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e2)
end
