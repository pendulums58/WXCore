-- WXDi-P11-046 幻怪姫　翠子//メモリア
-- 【常】：このシグニが中央のシグニゾーンにあるかぎり、このシグニのパワーは＋3000され、このシグニは「【常】：あなたのエナゾーンに緑のカードが３枚以上あるかぎり、このシグニは対戦相手の効果によってダウンしない。」を得る。
-- 【自】：このシグニがアタックしたとき、このターンにあなたがピースを使用していた場合、対戦相手のシグニゾーン１つを指定する。次の対戦相手のターンの間、対戦相手はそのシグニゾーンにあるシグニでアタックできない。
local s,id=GetID()
function s.center(e) return e:GetHandler():IsInZone("signi_center") end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(s.center)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- [の間] 얻는 【常】. 《サーバント　＃》는 무색이라 세지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_NO_DOWN_BY_OPP)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e)
    return s.center(e) and Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_GREEN) end,e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>=3
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_ATTACK)
  e3:SetCondition(function(e,tp) return Duel.GetPiecesUsedCount(tp)>0 end)
  e3:SetOperation(function(e,tp)
    local z=Duel.SelectZone(tp,Duel.GetSigniZones(1-tp))
    if not z then return end
    -- [の間] 次の対戦相手のターンの間, 그 존에 있는 시그니
    local now=Duel.GetTurnCount()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_ATTACK)
    e1:SetTargetRange(0,LOCATION_SZONE)
    e1:SetTarget(function(e2,x) return x:GetZone()==z end)
    e1:SetCondition(function() return Duel.GetTurnCount()>now end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
