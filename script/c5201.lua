-- WXDi-P05-008 VJ.WOLF　3rdVerse-ALT
-- 【出】：あなたの場にいるアシストルリグのレベルの合計１につき【エナチャージ１】をする。
-- 【起】《ターン１回》《緑》《緑》《無》：対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》《緑×0》：このターン、あなたのエナゾーンにあるカードは【マルチエナ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local n=0
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ASSIST,0,nil):Iter() do n=n+x:GetLevel() end
    if n>0 then Duel.EnaCharge(tp,n) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{G}{G}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    -- [の間] 「このターン」 나중에 에나에 놓인 카드도(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MULTI_ENA)
    e1:SetTargetRange(LOCATION_ENA,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
