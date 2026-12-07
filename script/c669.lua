-- WX25-P3-110 コードイート　ミズゼリー
-- 【出】：あなたのデッキの一番上を公開する。あなたの場にそのカードと共通する色を持つルリグがいる場合、そのカードをこのシグニの下に置く。（表向きで置く）
-- 【起】《ダウン》：このシグニの下からカード１枚を手札に加える。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local x=aux.RevealTop(tp,1):GetFirst()
    if not x or not h:IsLocation(LOCATION_SIGNI) then return end
    local ok=false
    for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      for _,k in ipairs(COLORS) do if x:IsColor(k) and l:IsColor(k) then ok=true end end
    end
    if ok then Duel.PutUnder(h,x) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local g=e:GetHandler():GetUnderGroup()
    if g:GetCount()>0 then Duel.SendToHand(Duel.SelectCards(tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
