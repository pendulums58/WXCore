-- WXDi-P04-057 紅将　ベディヴィエール
-- 【常】：このシグニは中央のシグニゾーンにあるかぎり、「【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。①対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。②対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,2))
  g:SetCode(EVENT_ATTACK)
  g:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      Duel.SelectTarget(tp,s.NoCenterColor(1-tp),tp,0,LOCATION_ENA,1,1,nil)
    else
      local lim=aux.BanishPowerLimit(e,2000)
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then Duel.SendToTrash(tc,REASON_EFFECT) else Duel.Banish(tc) end
  end)
  s.CenterGrant(c,aux.Ability(id,0),g)
end
-- 「p의 センタールリグと共通する色を持たない」 카드(무색은 어느 색과도 공통하지 않는다)
function s.NoCenterColor(p)
  return function(x)
    local lc=Duel.GetMatchingGroup(nil,p,LOCATION_LRIG,0,nil):GetFirst()
    return x:GetColor()&(lc and lc:GetColor() or 0)==0
  end
end
-- 「このシグニは中央のシグニゾーンにあるかぎり、…を得る」([の間] 【常】)
function s.CenterGrant(c,desc,g)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(desc)
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler() and x:IsInZone("signi_center") end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
end
