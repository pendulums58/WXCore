-- WX25-CP1-075 姫木メル
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜ブルアカ＞のシグニがある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】《ターン１回》：このシグニがシグニ１体とバトルしたか、あなたのライフクロス１枚がクラッシュされたとき、ターン終了時まで、このシグニのパワーを－2000する。」を得る。
-- 【絆自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、【エナチャージ１】をする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に他の＜ブルアカ＞のシグニがある場合」
local function other_ba(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and other_ba(e,tp) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで. 조건 두 가지의 한 능력이라 《ターン１回》를 같이 센다.
    -- 배틀이 정해졌을 때 발동하고, 0이 되어 떠나도 배틀하려던 대로(FAQ 1·2)
    local used=false
    local function minus(e2)
      used=true
      local h=e2:GetHandler()
      if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e2,h,-2000) end
    end
    local g1=Effect.CreateEffect(e:GetHandler())
    g1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EVENT_BATTLE)
    g1:SetCondition(function() return not used end)
    g1:SetOperation(minus)
    g1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(e:GetHandler())
    g2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g2:SetDescription(aux.Stringid(id,0))
    g2:SetCode(EVENT_CRUSHED)
    g2:SetRange(LOCATION_SIGNI)
    g2:SetCondition(function(e2,tp2,eg,ep) return not used and ep==tp2 end)
    g2:SetOperation(minus)
    g2:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EVENT_CRUSHED)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCountLimit(1)
  eb:SetCondition(aux.BondCon(function(e,tp,eg,ep) return ep~=tp and Duel.GetCrusher()==e:GetHandler() end))
  eb:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(eb)
end
