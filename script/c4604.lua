-- WXDi-CP02-059 狐坂ワカモ
-- 【自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、あなたのエナゾーンから＜ブルアカ＞のカード３枚をトラッシュに置いてもよい。そうした場合、このターンの、次のルリグアタックステップ開始時、対戦相手のライフクロス１枚をクラッシュする。
-- 【絆起】アップ状態のルリグ２体をダウンする：【エナチャージ１】
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②【エナチャージ１】
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    return ep~=tp and Duel.GetCrusher()==e:GetHandler()
      and Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil):GetCount()>=3
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if g:GetCount()<3 then return end
    Duel.SendToTrash(Duel.SelectCards(tp,g,3,3),REASON_EFFECT)
    -- 遅延効果: 場を離れたり能力を失っても次のルリグアタックステップ開始時に発動(FAQ 2/3)
    local d=Effect.CreateEffect(e:GetHandler())
    d:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    d:SetDescription(aux.Ability(id,0))
    d:SetCode(EVENT_LRIG_ATTACK_STEP)
    d:SetCountLimit(1)
    d:SetReset(RESET_PHASE+PHASE_END)
    d:SetOperation(function(e2,tp2) Duel.Crush(1-tp2,1) end)
    Duel.RegisterEffect(d,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsDown() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end))
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsDown() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2))
  end)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsDown() end,tp,0,LOCATION_SIGNI,nil)
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if op==0 then
      if g:GetCount()>0 then Duel.Banish(Duel.SelectCards(tp,g,1,1)) end
    else
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
