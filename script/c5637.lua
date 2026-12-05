-- WXDi-P12-010 残黒の巫女　タマヨリヒメ
-- 【常】：あなたの、場とエナゾーンにある《ディソナアイコン》のシグニは追加で黒を得る。
-- 【起】《ターン１回》《黒》《黒》：あなたの場に《ディソナアイコン》のシグニが２体以上ある場合、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
-- 【起】エクシード４：あなたのトラッシュから《ディソナアイコン》のシグニを３枚まで対象とし、それらを場に出す。
local s,id=GetID()
function s.dis(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end
function s.initial_effect(c)
  -- [の間] 【常】 원래 색도 남아 그 색으로도 낼 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ADD_COLOR)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE+LOCATION_ENA,0)
  e1:SetTarget(function(e,x) return s.dis(x) end)
  e1:SetValue(COLOR_BLACK)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if Duel.GetMatchingGroup(s.dis,tp,LOCATION_SIGNI,0,nil):GetCount()<2 then return end
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.dis,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e3:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e3)
end
