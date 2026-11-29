-- WXEX2-50 大幻蟲　エンマコロギ
-- 【常】：対戦相手の場に【チャーム】があるかぎり、このシグニは【シャドウ】を得る。
-- 【出】《黒》：このシグニをチアガールにする。
-- 【起】《ターン１回》《黒×0》：対戦相手のトラッシュからシグニ１枚を対象とし、それを対戦相手の場に出す。その後、あなたのトラッシュからこの方法で場に出たシグニ以下のレベルを持つ＜凶蟲＞のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：あなたのトラッシュから＜凶蟲＞のシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
s.kyouchu=aux.ClassFilter(0,RACE_KYOUCHU)
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetCharm()~=nil end,e:GetHandlerPlayer(),0,LOCATION_SZONE,nil):GetCount()>0
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{B}")
  -- 상대 장에 못 냈으면 「この方法で場に出たシグニ」가 없다(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_TRASH,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    Duel.PutOnField(tc,1-tp)
    if not tc:IsLocation(LOCATION_SZONE) then return end
    local lv=tc:GetLevel()
    local x=Duel.SelectTarget(tp,function(w) return s.kyouchu(w) and w:GetLevel()<=lv end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.kyouchu,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e9:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
