-- WXDi-CP02-085 朝比奈フィーナ
-- 【自】《ターン１回》：あなたのターンの間、あなたのエナゾーンにカード１枚が置かれたとき、ターン終了時まで、このシグニのパワーを＋3000する。
-- 【自】：このシグニがアタックしたとき、このシグニのパワーが5000以上であなたの場に他の＜ブルアカ＞のシグニがある場合、対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【絆常】：このシグニのパワーは＋4000される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_ENA)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and eg:Filter(function(x) return x:GetControler()==tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e) aux.AddPower(e,e:GetHandler(),3000) end) -- [まで]
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp)
    return e:GetHandler():GetPower()>=5000
      and Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=2000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
  -- [の間] 【絆常】
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_UPDATE_POWER)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(aux.BondCon())
  e3:SetValue(4000)
  c:RegisterEffect(e3)
end
