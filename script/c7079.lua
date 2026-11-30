-- WXK11-008 龍滅熱鎖
-- 以下の３つを行う。
-- ①対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②《赤》を支払ってもよい。そうした場合、対戦相手は自分のエナゾーンのカードが７枚になるように、エナゾーンからカードをトラッシュに置く。
-- ③《緑》《緑》《緑》を支払ってもよい。そうした場合、あなたのデッキの一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- ①은 맞는 시그니가 있으면 강제(FAQ 2). 순서는 ①②③, ②는 ①로 바니시된 카드까지 센다(FAQ 1·3)
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(function(e,tp)
    local function pay(cost) return Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost) end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
    if pay("{R}") then
      local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
      local n=g:GetCount()-7
      if n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,n,n),REASON_EFFECT) end
    end
    if pay("{G}{G}{G}") then Duel.SendToLife(Duel.GetDecktopGroup(tp,1)) end
  end)
  c:RegisterEffect(e1)
end
