-- WXDi-CP02-061 棗イロハ
-- 【出】《黒》：あなたのトラッシュから＜ブルアカ＞のシグニ１枚を対象とし、それを場に出す。
-- 【起】手札から＜ブルアカ＞のカードを２枚捨てる：このシグニの下に《虎丸》が無い場合、クラフトの《虎丸》１つをこのシグニの下に置く。
-- 【絆起】アップ状態のルリグ２体をダウンする：対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらのパワーをそれぞれ－2000する。
-- ライフバースト：対戦相手のレベル２以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local TORAMARU=4643
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.DiscardCost(2,ba))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    if h:GetUnderGroup():Filter(function(x) return x:IsCardName(TORAMARU) end,nil):GetCount()>0 then return end
    local x=Duel.AddCraft(TORAMARU,tp)
    if x then Duel.PutUnder(h,x) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(aux.BondCon(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsDown() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end))
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsDown() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2))
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil):Iter() do
      aux.AddPower(e,tc,-2000) -- [まで]
    end
  end)
  c:RegisterEffect(e3)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(lb)
end
