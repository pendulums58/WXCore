-- WX25-CD1-19 小鳥遊ホシノ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、【エナチャージ１】をし、あなたのライフクロスが２枚以下の場合、追加で【エナチャージ１】をする。
-- 【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【絆出】《無》《無》《無》：対戦相手のパワー8000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場にあるすべてのシグニが＜ブルアカ＞の場合」: 이 시그니 혼자여도 된다(FAQ 1)
local function all_ba(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and all_ba(tp) end)
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()<=2 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() end)
  e2:SetTarget(aux.BanishPowerTarget(3000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  -- 絆을 얻은 뒤 장에 나와야 발동(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetEnaCost("{C}{C}{C}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=8000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
