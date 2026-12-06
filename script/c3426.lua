-- WX24-P2-003 集中紅火
-- 手札をすべて捨て、カードを５枚引く。その後、この効果で捨てた赤のカード１枚につき対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカードを１枚まで対象とし、それらをトラッシュに置く。
-- 《リコレクトアイコン》［４枚以上］追加で、対戦相手のセンタールリグがレベル３以上の場合、対戦相手のエナゾーンからカードを２枚まで対象とし、それらをトラッシュに置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 패가 0장이어도 5장 뽑는다(FAQ 2). 덱이 모자라도 끝까지 처리한 뒤 리프레시(FAQ 3)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local red=h:Filter(function(x) return x:IsColor(COLOR_RED) end,nil):GetCount()
    if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
    Duel.Draw(tp,5)
    if red>0 then
      local col=aux.CenterColor(1-tp)
      local g=Duel.SelectTarget(tp,function(x) return x:GetColor()&col==0 end,tp,0,LOCATION_ENA,0,red,nil)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
    if not recollect(tp,4) then return end
    local oc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if not (oc and oc:GetLevel()>=3) then return end
    local g=Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,0,2,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
