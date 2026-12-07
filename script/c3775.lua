-- WX25-CP1-066 白石ウタハ
-- 【起】手札から＜ブルアカ＞のカードを１枚捨てる：あなたの場に《雷ちゃん》がない場合、クラフトの《雷ちゃん》１つを場に出す。
-- 【起】このシグニを場からトラッシュに置く：あなたの《雷ちゃん》１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋4000する。
-- 【絆自】：あなたのアタックフェイズ開始時、アップ状態のこのシグニをダウンしてもよい。そうした場合、カードを１枚引く。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local RAI=3803  -- 《雷ちゃん》(WX25-CP1-TK1A)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(aux.DiscardCost(1,ba))
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(function(x) return x:IsCardName(RAI) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then return end
    local x=Duel.AddCraft(RAI,tp)
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SendToTrash(e:GetHandler(),REASON_COST)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsCardName(RAI) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(4000)
    e1:SetReset(RESET_PHASE+PHASE_END,(Duel.GetTurnPlayer()==tp and 2 or 3))
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,2))
  eb:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp end))
  eb:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and h:IsUp() and Duel.SelectYesNo(tp) then
      Duel.Down(h)
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(eb)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
  end)
  c:RegisterEffect(e4)
end
