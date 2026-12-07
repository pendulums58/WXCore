-- WX25-P2-073 コードアート　Aメリカンドッグメーカー
-- 【自】：このシグニがアタックしたとき、このターンにあなたがスペルを使用していた場合、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
-- ライフバースト：手札を１枚捨て、カードを３枚引く。（手札を捨てられなくてもカードを引ける）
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
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetSpellsUsedCount(tp)>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    Duel.SelectTarget(tp,function(x) return nocommon(x,lc) end,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    aux.Discard(tp,1)
    Duel.Draw(tp,3)
  end)
  c:RegisterEffect(e2)
end
