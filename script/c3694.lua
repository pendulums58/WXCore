-- WX25-CD1-12 大野ツクヨ
-- 【起】《ダウン》：次の対戦相手のターン終了時まで、このシグニのパワーを＋4000し、このシグニは「【自】《ターン１回》：あなたのライフクロス１枚がクラッシュされたとき、あなたのデッキの一番上を公開する。そのカードが＜ブルアカ＞の場合、【エナチャージ１】をする。」を得る。
-- 【絆常】：このシグニのパワーは＋4000される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(aux.SelfDownCost)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    local n=(Duel.GetTurnPlayer()==tp and 2 or 3)
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(4000)
    e1:SetReset(RESET_PHASE+PHASE_END,n)
    h:RegisterEffect(e1)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_CRUSHED)
    g:SetRange(LOCATION_SIGNI)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg,ep) return ep==tp2 end)
    g:SetOperation(function(e2,tp2)
      local x=aux.RevealTop(tp2,1):GetFirst()
      if x and ba(x) then Duel.EnaCharge(tp2,1) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,n)
    h:GrantEffect(g)
  end)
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
end
