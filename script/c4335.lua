-- WX26-P1-073 幻怪　ヤタガラス
-- 【常】：あなたのシグニは「【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりにこのシグニを場からトラッシュに置いてもよい。」を得る。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》《コインアイコン》：対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE)
  g:SetCode(EFFECT_GUARD_COST)
  g:SetRange(LOCATION_SZONE)
  g:SetLabel(GUARD_COST_SIGNI_ALT)
  -- [の間] あなたのシグニは【常】（ガード代替）を得る
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(3)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
