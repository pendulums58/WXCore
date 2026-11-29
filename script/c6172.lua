-- WXEX2-59 幻怪　テケテケ
-- 【レイヤー】あなたの＜怪異＞のシグニは《レイヤーアイコン》の能力を得る
-- 《レイヤーアイコン》【常】：このシグニはパワーが12000以上であるかぎり、【Ｓランサー】を得る。
-- 【出】：あなたの他の＜怪異＞のシグニ１体を対象とし、ターン終了時まで、このシグニはそれの《レイヤーアイコン》能力１つを得る。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
s.kaii=aux.ClassFilter(0,RACE_KAII)
function s.initial_effect(c)
  -- [の間] 【レイヤー】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_S_LANCER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return s.kaii(x) and x:GetPower()>=12000 end)
  e1:SetProperty(aux.LayerProp(1))
  c:RegisterEffect(e1)
  -- [まで] 얻은 능력도 【レイヤー】로 다른 ＜怪異＞에(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return s.kaii(x) and aux.HasLayer(x) end,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SZONE) then Duel.GainLayer(h,tc,aux.SelectLayer(tp,tc),RESET_PHASE+PHASE_END) end
  end)
  c:RegisterEffect(e2)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e9)
end
