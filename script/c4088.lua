-- WX25-P3-007 紆余曲直
-- 【エナチャージ３】をする。その後、あなたのエナゾーンからカードを３枚まで対象とし、それらを手札に加える。
-- 《リコレクトアイコン》［４枚以上］追加でエクシード３を支払ってもよい。そうした場合、次のあなたのアタックフェイズ開始時、あなたのシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋8000し、それは【Ｓランサー】を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    Duel.EnaCharge(tp,3)
    -- 방금 놓인 카드도 대상이 된다(FAQ 1)
    local g=Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,3,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
    if not recollect(tp,4) or not aux.PayExceed(tp,3) then return end
    local done=false
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e2:SetDescription(aux.Ability(id,0))
    e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e2:SetCondition(function(e3,tp2) return not done and Duel.GetTurnPlayer()==tp2 end)
    e2:SetTarget(function(e3,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      done=true
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,LOCATION_SIGNI,0,1,1,nil)
    end)
    e2:SetOperation(function(e3)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e3)) then return end
      -- [まで] 次の対戦相手のターン終了時まで
      local e4=Effect.CreateEffect(h)
      e4:SetType(EFFECT_TYPE_SINGLE)
      e4:SetCode(EFFECT_UPDATE_POWER)
      e4:SetValue(8000)
      e4:SetReset(RESET_PHASE+PHASE_END,2)
      tc:RegisterEffect(e4)
      local e5=Effect.CreateEffect(h)
      e5:SetType(EFFECT_TYPE_SINGLE)
      e5:SetCode(EFFECT_S_LANCER)
      e5:SetReset(RESET_PHASE+PHASE_END,2)
      tc:GrantEffect(e5)
    end)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
