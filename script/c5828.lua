-- WXDi-P14-056 羅星　カーニバル//フェゾーネ
-- 【自】：このシグニがアタックしたとき、手札を１枚捨ててもよい。そうした場合、以下の３つから１つを選ぶ。
-- ①対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②カードを１枚引く。
-- ③【エナチャージ１】
-- 【起】《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 어택 한 번에 1장만 버리고 하나만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) or aux.Discard(tp,1)==0 then return end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    if m==0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,3000) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    elseif m==1 then
      Duel.Draw(tp,1)
    else
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCoinCost(5)
  e2:SetTarget(aux.BanishPowerTarget(10000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
