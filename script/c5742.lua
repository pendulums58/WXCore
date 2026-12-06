-- WXDi-P13-052 幻獣神　ウルフレンド//ディソナ
-- 【常】：このシグニはパワーが30000以上であるかぎり、「【常】：このシグニは対戦相手の効果によって新たに能力を得られない。」を得る。
-- 【自】：このシグニがアタックしたとき、あなたの場に《散散　緑姫》がいる場合、パワーがこのシグニのパワーの半分以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《無》：ターン終了時まで、このシグニのパワーを＋5000する。
-- ライフバースト：カードを１枚引き【エナチャージ２】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 파워 30000 이상인 동안 「対戦相手の効果によって新たに能力を得られない」
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_GAIN_ABILITY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(1)
  e1:SetCondition(function(e) return e:GetHandler():GetPower()>=30000 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(5704) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local half=e:GetHandler():GetPower()//2
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=half end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetEnaCost("{C}")
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,2)
  end)
  c:RegisterEffect(e4)
end
