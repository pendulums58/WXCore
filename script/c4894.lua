-- WXDi-P00-068 コードメイズ　カワニイ
-- 【出】：あなたのシグニ１体を対象とし、それをあなたの他のシグニゾーン１つに配置してもよい。そうした場合、ターン終了時まで、それのパワーを＋３０００する。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《緑》《緑》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  -- 빈 존이 없으면 옮기지 못하고 ＋3000도 없다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local zs={}
    for _,z in ipairs(Duel.GetSigniZones(tp)) do
      if z~=tc:GetZone() and Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,LOCATION_SZONE,0,nil):GetCount()==0 then zs[#zs+1]=z end
    end
    if #zs==0 or not Duel.SelectYesNo(tp) then return end
    local z=Duel.SelectZone(tp,zs)
    if z and Duel.MoveSigni(tc,z) then aux.AddPower(e,tc,3000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{G}{G}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{G}{G}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
