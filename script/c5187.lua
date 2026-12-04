-- WXDi-P04-082 凶将　ブルータス
-- 【常】：このシグニは中央のシグニゾーンにあるかぎり、「【自】：このシグニがアタックしたとき、あなたか対戦相手のデッキの上からカードを４枚トラッシュに置く。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.Stringid(id,1),aux.Stringid(id,2))==0 and tp or 1-tp
    local d=Duel.GetDecktopGroup(p,4)
    if d:GetCount()>0 then Duel.SendToTrash(d,REASON_EFFECT) end
  end)
  s.CenterGrant(c,aux.Ability(id,0),g)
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
