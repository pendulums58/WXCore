-- WXDi-P15-010 防衛者MC.LION-3rd
-- 【出】：あなたのデッキの上からカードを５枚見る。その中から＜防衛派＞のシグニ１枚を場に出し、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ターン１回》アップ状態の＜防衛派＞のシグニ１体をダウンする：対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。
-- 【起】《ゲーム１回》《白×0》：あなたのシグニゾーン１つに【ゲート】１つを置く。
local s,id=GetID()
function s.gate(tp)
  local zones={}
  for _,z in ipairs(Duel.GetSigniZones(tp)) do
    if not Duel.HasGate(z) then zones[#zones+1]=z end
  end
  local z=Duel.SelectZone(tp,zones)
  if z then Duel.PlaceGate(z) end
end
s.bou=aux.ClassFilter(SYS_BOUEIHA,0)  -- ＜防衛派＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==0 or Duel.CanPutAll(sg,tp) end)
    local x=Duel.SelectCards(tp,g:Filter(s.bou,nil),0,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return s.bou(x) and x:IsUp() end,tp,LOCATION_SIGNI,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.Down(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp) s.gate(tp) end)
  c:RegisterEffect(e3)
end
