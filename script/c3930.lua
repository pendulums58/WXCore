-- WX25-P1-073 小右砲 エペナナ
-- 《クロスアイコン》《爆左砲　コック》か《小左砲　ウスピー》の右
-- 【クロス自】《ターン１回》：このシグニが《ヘブン》したとき、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
-- ライフバースト：手札を１枚捨て、カードを３枚引く。（手札を捨てられなくてもカードを引ける）
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function nocommon(x,lc)
  if not lc then return true end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return false end end
  return true
end
function s.initial_effect(c)
  aux.AddCross(c,3932,CROSS_RIGHT)
  aux.AddCross(c,3929,CROSS_RIGHT)
  local h1=Effect.CreateEffect(c)
  h1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  h1:SetDescription(aux.Ability(id,1))
  h1:SetCode(EVENT_HEAVEN)
  h1:SetRange(LOCATION_SIGNI)
  h1:SetCountLimit(1)
  h1:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) end)
  h1:SetOperation(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    local tc=Duel.SelectTarget(tp,function(x) return nocommon(x,lc) end,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
    if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(h1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    aux.Discard(tp,1)
    Duel.Draw(tp,3)
  end)
  c:RegisterEffect(lb)
end
