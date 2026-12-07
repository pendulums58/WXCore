-- WX25-P3-085 羅菌　ユーグレナ
-- 【自】：あなたの＜微菌＞のシグニの【出】【起】能力のコストとしてこのカードが捨てられたとき、あなたの＜微菌＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、カードを１枚引く。」を得る。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
-- 「あなたの＜微菌＞のシグニの【出】【起】能力のコストとしてこのカードが捨てられたとき」: 그 능력을 처리한 뒤 발동(WX25-P3-071 FAQ 1)
local function cost_discarded(e,tp,eg,ep,ev,re,r,rp)
  if rp~=tp or r&REASON_DISCARD==0 or r&REASON_COST==0 or not re or not e:GetHandler():IsPreviousLocation(LOCATION_HAND) then return false end
  local src=re:GetHandler()
  return src~=nil and src:IsSigni() and src:IsClass(0,RACE_BIKIN) and re:IsAbilityType(ABILITY_ON_PLAY+ABILITY_IGNITION)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(cost_discarded)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_BIKIN),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_CRUSHED)
    g:SetRange(LOCATION_SIGNI)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg,ep) return ep~=tp2 and Duel.GetCrusher()==e2:GetHandler() end)
    g:SetOperation(function(e2,tp2) Duel.Draw(tp2,1) end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e9:SetOperation(function(e) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end end)
  c:RegisterEffect(e9)
end
