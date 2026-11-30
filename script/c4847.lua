-- WXDi-P00-015 奏救の鍵主　ウムル＝トレ
-- 【チーム】＜アンシエント・サプライズ＞
-- 【チーム起】《ターン１回》《青×0》：あなたのシグニ１体を対象とし、それを他のシグニゾーン１つに配置する。
-- 【出】：ターン終了時まで、対戦相手のシグニゾーン１つを消す。
local s,id=GetID()
s.team="アンシエント・サプライズ"
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  -- 시그니가 있는 존에는 옮길 수 없다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local zs={}
    for _,z in ipairs(Duel.GetSigniZones(tp)) do
      if z~=tc:GetZone() and Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,LOCATION_SZONE,0,nil):GetCount()==0 then zs[#zs+1]=z end
    end
    if #zs==0 then return end
    local z=Duel.SelectZone(tp,zs)
    if z then Duel.MoveSigni(tc,z) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  -- 그 존의 카드는 트래시로, 끝나도 돌아오지 않는다. 【ゲート】·【ウィルス】는 사라진다(FAQ 2~6)
  e2:SetOperation(function(e,tp)
    local zs=Duel.GetSigniZones(1-tp)
    if #zs==0 then return end
    local z=Duel.SelectZone(tp,zs)
    if not z then return end
    Duel.RemoveZone(z)
    -- [の間] 「ターン終了時まで」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetOperation(function() Duel.RestoreZone(z) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
