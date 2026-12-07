-- WX25-P1-113 凶美　スミエ
-- 【出】：対戦相手のトラッシュからシグニ１枚を対象とし、それをデッキの一番下に置く。その後、以下の２つから１つを選ぶ。
-- ①この効果でデッキに移動したシグニと共通する色を持つ対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
-- ②この効果でデッキに移動したシグニと同じカード名の対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。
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
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_TRASH,1,1,nil):GetFirst()
    if not x then return end
    Duel.SendToDeckBottom(x)
    if not x:IsLocation(LOCATION_MDECK) then return end
    local f
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      f=function(y) return y:IsSigni() and not nocommon(y,x) end
      local tc=Duel.SelectTarget(tp,f,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-2000) end
    else
      f=function(y) return y:IsSigni() and y:IsCardName(x:GetCode()) end
      local tc=Duel.SelectTarget(tp,f,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-3000) end
    end
  end)
  c:RegisterEffect(e1)
end
