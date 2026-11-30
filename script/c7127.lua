-- WXK11-056 羅原　Ｇｔ
-- 【起】《ダウン》：対戦相手のパワー1000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ダウン》アップ状態の赤のシグニ１体をダウンする：対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ダウン》アップ状態の赤のシグニ２体をダウンする：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 다운하는 빨강 시그니는 내 것만(FAQ 1). 이 시그니 자신은 《ダウン》으로 다운하므로 다른 시그니
  for i,v in ipairs{{0,1000},{1,5000},{2,10000}} do
    local n,power=v[1],v[2]
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetRange(LOCATION_SZONE)
    e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
      local h=e:GetHandler()
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_RED) and x:IsUp() end,tp,LOCATION_SZONE,0,h)
      if chk==0 then return h:IsUp() and g:GetCount()>=n end
      Duel.Down(h,REASON_COST)
      if n>0 then Duel.Down(Duel.SelectCards(tp,g,n,n),REASON_COST) end
    end)
    e1:SetTarget(aux.BanishPowerTarget(power))
    e1:SetOperation(aux.BanishOp)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
