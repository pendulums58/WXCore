-- WXEX2-04 清心の巫女　ユキ
-- 【自】《ターン１回》：シグニ１体がアタックしたとき、あなたのすべてのシグニを、好きなように配置し直してもよい。（シグニをチアゾーンからシグニゾーンに配置できる。その逆はできない）
-- 【起】《ターン１回》《白》：対戦相手のシグニ１体を対象とし、あなたのトラッシュから＜迷宮＞のシグニ１枚をデッキの一番下に置く。そうした場合、それをデッキの一番下に置く。
-- 【起】《メインフェイズアイコン》《アタックフェイズアイコン》エクシード１：シグニゾーン１つを指定する。このターンと次のターンの間、そこにあるシグニは能力を失い、新たに得られない。
local s,id=GetID()
function s.initial_effect(c)
  -- 【自】《ターン１回》 어느 쪽 시그니의 어택이든(FAQ 1). 「好きなように配置し直す」는 한 체씩 빈 존으로 옮기거나 자리를 바꾸는 것을 원하는 만큼(치어 → 시그니 존은 된다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:IsSigni() end)
  e1:SetOperation(function(e,tp)
    for _=1,4 do
      local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil),0,1):GetFirst()
      if not x then break end
      local zones={}
      for _,z in ipairs(Duel.GetSigniZones(tp)) do if z~=x:GetZone() then zones[#zones+1]=z end end
      local z=Duel.SelectZone(tp,zones)
      if not z then break end
      local y=Duel.GetMatchingGroup(function(w) return w:IsSigni() and w:GetZone()==z end,tp,LOCATION_SIGNI,0,nil):GetFirst()
      if y then
        if x:IsLocation(LOCATION_SIGNI) then Duel.SwapSigni(x,y) end
      else
        Duel.MoveSigni(x,z)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{W}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local m=Duel.SelectCards(tp,Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_MEIKYU),tp,LOCATION_TRASH,0,nil),1,1)
    if m:GetCount()==0 then return end
    Duel.SendToDeckBottom(m)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(Group.CreateGroup(tc)) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e3:SetExceedCost(1)
  e3:SetOperation(function(e,tp)
    local zones={}
    for _,z in ipairs(Duel.GetSigniZones(tp)) do zones[#zones+1]=z end
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do zones[#zones+1]=z end
    local z=Duel.SelectZone(tp,zones)
    if not z then return end
    -- [の間] 「このターンと次のターンの間」 나중에 놓인 시그니도(FAQ 4). 「効果を受けない」여도 얻은 능력은 잃는다(FAQ 1)
    for _,code in ipairs{EFFECT_LOSE_ABILITY,EFFECT_NO_GAIN_ABILITY} do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(code)
      e1:SetTargetRange(LOCATION_SIGNI,LOCATION_SIGNI)
      e1:SetTarget(function(ef,x) return x:IsSigni() and x:GetZone()==z end)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e3)
end
