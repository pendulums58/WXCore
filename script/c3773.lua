-- WX25-CP1-064 合歓垣フブキ
-- 【起】《ダウン》：次の対戦相手のターン終了時まで、このシグニのパワーを＋4000し、このシグニは「【自】：対戦相手のターン終了時、あなたのデッキの一番上を公開する。そのカードが＜ブルアカ＞の場合、対戦相手は手札を１枚捨てる。」を得る。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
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
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_TURN_END)
    g:SetRange(LOCATION_SIGNI)
    g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
    g:SetOperation(function(e2,tp2)
      local x=aux.RevealTop(tp2,1):GetFirst()
      if x and ba(x) then aux.Discard(1-tp2,1) end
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
  -- 「このターン、それがアタックしたとき」: 이 턴의 어택마다
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local fid=tc:GetFieldID()
    -- [の間] このターン
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.LifeBurst(id))
    g:SetCode(EVENT_ATTACK)
    g:SetCondition(function(e2,tp2,eg) return eg:GetFirst():GetFieldID()==fid end)
    g:SetOperation(function()
      if Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp)
        and Duel.SendToTrash(Duel.SelectDiscard(1-tp,3,3),REASON_EFFECT+REASON_DISCARD)==3 then return end
      Duel.NegateAttack()
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e3)
end
