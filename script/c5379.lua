-- WXDi-P07-065 コードライド　レイラ//メモリア
-- 【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを自身の下にあるすべてのシグニのパワーの合計と同じだけ＋（プラス）する。その後、このシグニのパワーが15000以上の場合、《赤》《赤》《無》を支払ってもよい。そうした場合、対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【出】：あなたのデッキの一番上のカードをこのシグニの下に置く。
-- 【起】《コインアイコン》：あなたのデッキの一番上のカードをこのシグニの下に置く。
-- （シグニの下に置かれるカードは表向きである）
local s,id=GetID()
function s.initial_effect(c)
  -- 처리한 뒤 정면과 배틀(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local sum=0
    for x in h:GetUnderGroup():Iter() do if x:IsSigni() then sum=sum+x:GetPower() end end
    if sum>0 then aux.AddPower(e,h,sum) end  -- [まで] ターン終了時まで
    if h:GetPower()<15000 or not Duel.CanPayEna(tp,"{R}{R}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}{R}{C}") then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(s.under)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCoinCost(1)
  e3:SetOperation(s.under)
  c:RegisterEffect(e3)
end
function s.under(e,tp)
  local h=e:GetHandler()
  local g=Duel.GetDecktopGroup(tp,1)
  if g:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,g) end
end
