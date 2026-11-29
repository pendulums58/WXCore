-- WXEX2-48 色欲の魔人　アスモデ
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュから＜悪魔＞のシグニ１枚を対象とし、あなたのライフクロスが０枚の場合、それをライフクロスに加える。
-- 【出】《黒》：このシグニをチアガールにする。
-- 【起】《ターン１回》手札をすべて捨てる：あなたのトラッシュからレベル３以下の＜悪魔＞のシグニ１枚を対象とし、それを場に出す。この能力のコストでカードを２枚以上捨てた場合、代わりにあなたのトラッシュから＜悪魔＞のシグニを３枚まで対象とし、それらを場に出す。
-- ライフバースト：あなたのデッキの一番上のカードをライフクロスに加え、手札を２枚捨てる。
local s,id=GetID()
s.akuma=aux.ClassFilter(0,RACE_AKUMA)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.akuma,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()==0 then Duel.SendToLife(tc) end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{B}")
  -- 패가 0장이어도 쓸 수 있다(FAQ 2). 버린 카드도 낼 수 있다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    e:SetLabel(g:GetCount())
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_COST+REASON_DISCARD) end
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()>=2 then
      Duel.SelectTarget(tp,s.akuma,tp,LOCATION_TRASH,0,0,3,nil)
    else
      Duel.SelectTarget(tp,function(x) return s.akuma(x) and x:GetLevel()<=3 end,tp,LOCATION_TRASH,0,1,1,nil)
    end
  end)
  e3:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if x then Duel.SendToLife(x) end
    aux.Discard(tp,2)
  end)
  c:RegisterEffect(e9)
end
