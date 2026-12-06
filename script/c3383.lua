-- WX24-P1-043 コードアクセル　ダンプカー
-- 【ライズ】あなたの赤のシグニ３体の上に置く
-- 【常】：このシグニは下にレベル１のシグニがあるかぎり、「【常】：対戦相手の効果によってダウンしない。」を得る。レベル２のシグニがあるかぎり、「【常】：対戦相手の効果によって新たに能力を得られない。」を得る。レベル３のシグニがあるかぎり、「【自】：このシグニがアタックしたとき、対戦相手は【シグニバリア】１つを失う。」を得る。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
-- 아래에 레벨 lv의 시그니가 있는가
local function under(lv)
  return function(e) return e:GetHandler():GetUnderGroup():Filter(function(x) return x:IsSigni() and x:GetLevel()==lv end,nil):GetCount()>0 end
end
function s.initial_effect(c)
  aux.AddRise(c,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,3)
  -- [の間] 【常】 아래 카드에 따라 얻는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_NO_DOWN_BY_OPP)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(under(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_NO_GAIN_ABILITY)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetValue(1)
  e2:SetCondition(under(2))
  c:RegisterEffect(e2)
  -- 「【自】：このシグニがアタックしたとき、対戦相手は【シグニバリア】１つを失う。」를 얻는다
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e,tp) Duel.GainBarrier(1-tp,0,-1) end)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EFFECT_GRANT)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCondition(under(3))
  e3:SetLabelObject(g)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(aux.BanishPowerTarget(10000))
  e4:SetOperation(aux.BanishOp)
  c:RegisterEffect(e4)
end
