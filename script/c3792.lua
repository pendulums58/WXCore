-- WX25-CP1-083 鰐渕アカリ(正月)
-- 【起】手札から＜ブルアカ＞のカードを１枚捨てる：このシグニの下に《給食推進車両》がない場合、クラフトの《給食推進車両》１つをこのシグニの下に置く。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local CAR=3804  -- 《給食推進車両》(WX25-CP1-TK2A)
function s.initial_effect(c)
  -- 놓은 뒤 레벨이 루리그를 넘으면 룰 처리로 트래시, 크래프트는 제외(TK2A FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(aux.DiscardCost(1,ba))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or h:GetUnderGroup():Filter(function(x) return x:IsCardName(CAR) end,nil):GetCount()>0 then return end
    local x=Duel.AddCraft(CAR,tp)
    if x then Duel.PutUnder(h,x) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(4000)
  c:RegisterEffect(eb)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") and tc:IsRelateToEffect(e) then
      aux.AddPower(e,tc,-12000)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e3)
end
