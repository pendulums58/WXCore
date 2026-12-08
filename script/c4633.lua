-- WXDi-CP02-095 牛牧ジュリ
-- 【出】エナゾーンから＜ブルアカ＞のカード１枚をトラッシュに置く：対戦相手のシグニ１体を対象とし、それを他のシグニゾーン１つに配置してもよい。ターン終了時まで、それのパワーを－3000する。
-- 【絆自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local empty={}
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do
      if z~=tc:GetZone() and Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,0,LOCATION_SIGNI,nil):GetCount()==0 then
        empty[#empty+1]=z
      end
    end
    if #empty>0 and Duel.SelectYesNo(tp) then
      local z=Duel.SelectZone(tp,empty)
      if z then Duel.MoveSigni(tc,z) end
    end
    aux.AddPower(e,tc,-3000) -- [まで]
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp end))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-2000) end -- [まで]
  end)
  c:RegisterEffect(e2)
end
