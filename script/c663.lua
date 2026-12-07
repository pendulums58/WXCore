-- WX25-P1-115 羅原 Dy
-- 【出】：あなたのデッキの一番上を公開する。あなたの場にそのカードと共通する色を持つルリグがいる場合、【エナチャージ１】をする。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function nocommon(x,lc)
  if not lc then return true end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return false end end
  return true
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not x then return end
    if Duel.GetMatchingGroup(function(l) return not nocommon(l,x) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
end
