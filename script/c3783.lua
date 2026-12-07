-- WX25-CP1-074 佐城トモエ
-- 【出】：あなたの他の＜ブルアカ＞のシグニを１体まで対象とし、ターン終了時まで、それのパワーを＋3000し、それは「【常】：このシグニは対戦相手にダメージを与えない。」と「【自】：このシグニがアタックしたとき、【エナチャージ１】をする。」を得る。
-- 【絆常】：【シャドウ（パワー8000以下のシグニ）】（このシグニは対戦相手のパワー8000以下のシグニによって対象にされない）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,0,1,e:GetHandler())
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local h=e:GetHandler()
    -- [まで] ターン終了時まで
    aux.AddPower(e,tc,3000)
    -- 데미지만 막는다: 어택의 크러시도 없고 【Ｓランサー】의 데미지도 없다. 【ランサー】 크러시는 된다(FAQ 1·2)
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EFFECT_NO_DAMAGE)
    g1:SetRange(LOCATION_SIGNI)
    g1:SetTargetRange(0,1)
    g1:SetTarget(function(e2,src) return src==e2:GetHandler() end)
    g1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(h)
    g2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g2:SetDescription(aux.Stringid(id,1))
    g2:SetCode(EVENT_ATTACK)
    g2:SetOperation(aux.EnaChargeOp(1))
    g2:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_SHADOW)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(function(e,x) return x~=nil and x:IsSigni() and x:GetPower()<=8000 end)
  c:RegisterEffect(eb)
end
