-- WXDi-P06-034 紅将姫　クーフーリン
-- 【ライズ】あなたのトラッシュにある＜武勇＞のシグニ２枚を下に重ねて場に出す（空いているシグニゾーンに出す）
-- 【常】：このシグニがバニッシュされる場合、代わりに「アップ状態のこのシグニをダウンし、このシグニの下からカード１枚とあなたのエナゾーンからカード１枚をトラッシュに置く。」をしてもよい。
-- 【常】：あなたの中央のシグニゾーンにあるシグニのパワーを＋3000する。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 트래시에 2장 없으면 낼 수 없다(FAQ 1)
  aux.AddRise(c,aux.ClassFilter(0,RACE_BUYU),2,nil,LOCATION_TRASH)
  -- [の間] 【常】 전부 할 수 있을 때만. 룰 처리 바니시도 한 번 대신하지만 다시 바니시된다(FAQ 2~4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_BANISH_REPLACE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x)
    return x:IsUp() and x:GetUnderGroup():GetCount()>0 and Duel.GetMatchingGroup(nil,x:GetControler(),LOCATION_ENA,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    local p=x:GetControler()
    Duel.Down(x)
    Duel.SendToTrash(Duel.SelectCards(p,x:GetUnderGroup(),1,1),REASON_EFFECT)
    Duel.SendToTrash(Duel.SelectCards(p,Duel.GetMatchingGroup(nil,p,LOCATION_ENA,0,nil),1,1),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SIGNI,0)
  e2:SetTarget(function(e,x) return x:IsInZone("signi_center") end)
  e2:SetValue(3000)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(aux.BanishPowerTarget(10000))
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
