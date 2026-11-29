-- WXEX2-81 包容の巨人　ギガス
-- 【常】：このシグニはこのカードの下にある＜天使＞のシグニが持つ色を得る。
-- 【自】：このシグニがアタックしたとき、あなたの場にある＜天使＞のシグニが持つ色の種類以下のレベルを持つ対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
-- 【出】：あなたのトラッシュからレベル４以下の＜天使＞のシグニを３枚まで対象とし、それらをこのシグニの下に置く。
-- 【常】：【マルチエナ】
local s,id=GetID()
s.tenshi=aux.ClassFilter(0,RACE_TENSHI)
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ADD_COLOR)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e)
    local col=0
    for x in e:GetHandler():GetUnderGroup():Iter() do if s.tenshi(x) then col=col|x:GetColor() end end
    return col
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=0
    for x in Duel.GetMatchingGroup(s.tenshi,tp,LOCATION_SZONE,0,nil):Iter() do col=col|x:GetColor() end
    local n=0
    while col~=0 do n=n+(col&1) col=col>>1 end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=n end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return s.tenshi(x) and x:GetLevel()<=4 end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e3)
  -- [の間] 【常】 【マルチエナ】 에나 존에서만
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_SINGLE)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetCode(EFFECT_MULTI_ENA)
  e4:SetRange(LOCATION_ENA)
  c:RegisterEffect(e4)
end
