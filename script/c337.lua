-- WX25-P2-046 ファミリア・エンハンス
-- あなたのデッキの上からカードを４枚見る。その中からあなたのセンタールリグと共通する色を持つカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function common(x,lc)
  if not lc then return false end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
      local a=Duel.SelectCards(tp,g:Filter(function(x) return common(x,lc) end,nil),0,2)
      if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
