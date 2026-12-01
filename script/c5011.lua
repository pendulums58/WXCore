-- WXDi-P02-043 ドライ＝インフルＤ型
-- 【ハーモニー】青のルリグ１体（このシグニが場に出たとき、あなたのアップ状態の青のルリグ１体をダウンしないかぎり、これをダウンする）
-- 【自】：このシグニがアタックしたとき、対戦相手のパワー10000以上のシグニを２体まで対象とし、《緑》《緑》《緑》《無》《無》《無》を支払ってもよい。そうした場合、それらをバニッシュする。
-- 【自】《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき、カードを１枚引き【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),1,function(x) return x:IsColor(COLOR_BLUE) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 or not Duel.CanPayEna(tp,"{G}{G}{G}{C}{C}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{G}{G}{G}{C}{C}{C}") then Duel.Banish(g) end
  end)
  c:RegisterEffect(e1)
  -- 대상이 된 때 트리거하고 그 효과가 끝난 뒤 발동한다. 코스트를 내지 않았어도 된다(FAQ 3·4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_TARGETED)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return rp~=tp and e:GetHandler():IsLocation(LOCATION_SZONE) end)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
end
