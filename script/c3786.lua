-- WX25-CP1-077 間宵シグレ
-- 【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、あなたの場に他の＜ブルアカ＞のシグニがある場合、対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に他の＜ブルアカ＞のシグニがある場合」
local function other_ba(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and other_ba(e,tp) end)
  e1:SetTarget(aux.BanishPowerTarget(3000))
  e1:SetOperation(aux.BanishOp)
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
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] このターン、次に
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.LifeBurst(id))
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
