-- WXDi-P02-002 ITTEN-TOPPA (ピース)
-- 【使用条件】あなたの場に赤と青のルリグがいる
-- 以下の４つから２つまで選ぶ。
-- ①対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- ③対戦相手の手札を１枚見ないで選び、捨てさせる。
-- ④カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_RED) and s.has(tp,COLOR_BLUE) end)
  -- 같은 것은 두 번 고를 수 없고, 다 고른 뒤 위에서부터 처리한다(FAQ 1·3). ①로 에나에 간 시그니도 ②에서 고를 수 있다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local ms=Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))
    table.sort(ms)
    for _,m in ipairs(ms) do
      if m==0 then
        local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if tc then Duel.Banish(tc) end
      elseif m==1 then
        local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
        if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
      elseif m==2 then
        local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
        if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD) end
      else
        Duel.Draw(tp,1)
      end
    end
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
