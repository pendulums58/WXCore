-- WXDi-CP02-TK03A 虎丸 (クラフト)
-- 【常】：これの上にある《棗イロハ》のパワーを＋5000する。
-- 【常】：これの上にある《棗イロハ》は「【自】：あなたのアタックフェイズ開始時、対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらのパワーをそれぞれ－3000する。」を得る。
local s,id=GetID()
local IROHA=4606 -- 《棗イロハ》
local function host_iroha(e,x) return x==e:GetHandler():GetHost() and x:IsCardName(IROHA) end
function s.initial_effect(c)
  -- [の間] 【常】 シグニの下にあるときのみ
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_UNDER)
  e1:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e1:SetTarget(host_iroha)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetRange(LOCATION_SIGNI)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  g:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil):Iter() do
      aux.AddPower(e,tc,-3000) -- [まで]
    end
  end)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e2:SetTarget(host_iroha)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
end
