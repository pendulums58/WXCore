-- WXDi-P15-011 プロフェッサー　防衛者Dr.タマゴ
-- 【出】：対戦相手のルリグ１体を対象とし、それを凍結する。
-- 【起】《ターン１回》アップ状態の＜防衛派＞のシグニ１体をダウンする：カードを１枚引くか、対戦相手は手札を１枚捨てる。
-- 【起】《ゲーム１回》《青×0》：あなたのシグニゾーン１つに【ゲート】１つを置く。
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
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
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
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.OPP_DISCARD1)==0 then Duel.Draw(tp,1) else aux.Discard(1-tp,1) end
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
