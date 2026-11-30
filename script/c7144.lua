-- WXK11-073 幻竜　バハムート
-- 【常】：【ランサー】
-- ライフバースト：好きな数の対戦相手のシグニを対象とし、ターン終了時まで、それらのパワーを合わせて－3000する。この効果では1000単位でしか数字を割り振ることができない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 「～を得る」가 아니라 「能力を得られない」와 상관없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LANCER)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
  -- 대상마다 1000 이상, 합계 3000을 나눈다
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,3,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local left,n=3,g:GetCount()
    for x in g:Iter() do
      n=n-1
      local v=n==0 and left or Duel.AnnounceNumber(tp,1,left-n)
      left=left-v
      aux.AddPower(e,x,-1000*v)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e2)
end
