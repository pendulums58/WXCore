-- WX24-P1-037 花代・木春菊
-- （このカードはレベル１のアシストルリグからしかグロウできない）
-- 【出】：対戦相手のパワー20000以下のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- 【出】《赤》《無》《無》：対戦相手のパワー20000以下のシグニを２体まで対象とし、ターン終了時まで、それらは「【常】：アタックできない。」を得る。
local s,id=GetID()
local function low(x) return x:IsSigni() and x:GetPower()<=20000 end
function s.initial_effect(c)
  -- 능력 줄 0은 괄호 규칙 설명이다
  for i,n in ipairs{1,2} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i))
    e1:SetCode(EVENT_ON_PLAY)
    if n==2 then e1:SetEnaCost("{R}{C}{C}") end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,low,tp,0,LOCATION_SIGNI,n==1 and 1 or 0,n,nil)
    end)
    e1:SetOperation(function(e)
      for x in Duel.GetTargets():Iter() do
        if x:IsRelateToEffect(e) then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end
      end
    end)
    c:RegisterEffect(e1)
  end
end
