-- WXDi-P12-051 翠魔姫　バン//ディソナ
-- 【常】：あなたのエナゾーンに《ディソナアイコン》のカードが３枚以上あるかぎり、このシグニのパワーは＋3000され、このシグニは【シャドウ（レベル３以上のシグニ）】を得る。
-- 【起】《ターン１回》《緑》《無》：対戦相手は自分のパワー10000以上のシグニ１体を選びエナゾーンに置く。
local s,id=GetID()
function s.con(e) return Duel.GetMatchingGroup(function(x) return x:IsSetCard(SET_DISSONA) end,e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>=3 end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(s.con)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 레벨 3 이상 시그니의 라이프 버스트도 막는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(s.con)
  e2:SetValue(function(e,sc) return sc~=nil and sc:IsSigni() and sc:GetLevel()>=3 end)
  c:RegisterEffect(e2)
  -- 대상이 아니라 【シャドウ】도 고를 수 있고, 바니시가 아니다(FAQ 2·3·4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{G}{C}")
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToEna(Duel.SelectCards(1-tp,g,1,1)) end
  end)
  c:RegisterEffect(e3)
end
