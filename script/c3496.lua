-- WX24-P2-089 コードメイズ　オバケヤシキ
-- 【出】エナゾーンから＜迷宮＞のシグニ１枚をトラッシュに置く：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。それを他のシグニゾーン１つに配置してもよい。（パワーが０以下になると、移動した後でルールによってバニッシュされる）
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 옮긴 뒤의 파워로 룰 처리(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.EnaTrashCost(1,aux.ClassFilter(0,RACE_MEIKYU)))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.AddPower(e,tc,-3000)
    -- 다른 빈 시그니 존으로
    local empty={}
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do
      if z~=tc:GetZone() and Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,0,LOCATION_SIGNI,nil):GetCount()==0 then empty[#empty+1]=z end
    end
    if #empty==0 or not Duel.SelectYesNo(tp) then return end
    local z=Duel.SelectZone(tp,empty)
    if z then Duel.MoveSigni(tc,z) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(e2)
end
