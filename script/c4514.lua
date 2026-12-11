-- WXDi-CP01-035 コード２４３４　朝日南アカネ
-- 【常】：対戦相手のターンの間、あなたの場に他の＜バーチャル＞のシグニがあるかぎり、あなたの＜バーチャル＞のシグニのパワーを＋2000する。
-- 【常】：あなたの場に他の＜世怜音女学院＞のシグニがあるかぎり、このシグニのパワーは＋2000される。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

local serene=aux.ClassFilter(0,RACE_SERENE)
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return virtual(x) end)
  e1:SetCondition(function(e)
    local h=e:GetHandler()
    return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- [の間] 【常】 2체면 서로 「他の」라 둘 다 ＋2000(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e)
    local h=e:GetHandler()
    return Duel.GetMatchingGroup(function(x) return x~=h and serene(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e2:SetValue(2000)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(lb)
end
