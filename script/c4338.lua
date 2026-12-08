-- WX26-P1-076 紅将　レオニダス
-- 【常】：このシグニが中央のシグニゾーンにあるかぎり、このシグニのパワーは＋4000される。
-- ライフバースト：手札を１枚捨て、カードを３枚引く。（手札を捨てられなくてもカードを引ける）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] このシグニが中央のシグニゾーンにあるかぎり、パワー＋4000
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():IsInZone("signi_center") end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 then
      local g=Duel.SelectDiscard(tp,1,1)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD) end
    end
    Duel.Draw(tp,3)
  end)
  c:RegisterEffect(lb)
end
