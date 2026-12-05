-- WXDi-P10-039 蒼魔姫　リッチレーサー
-- 【自】：対戦相手のアタックフェイズ開始時、カードを１枚引く。
-- 【自】：このカードが捨てられたとき、手札を１枚捨ててもよい。そうした場合、そのターン終了時、《青》《無》を支払ってもよい。そうした場合、このカードをトラッシュから場に出す。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 엔드 페이즈에 버려졌으면 그 턴 종료 시는 이미 지났다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_DISCARD~=0 and e:GetHandler():IsPreviousLocation(LOCATION_HAND)
  end)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) or aux.Discard(tp,1)==0 then return end
    local h=e:GetHandler()
    local fid=h:GetFieldID()
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      if not (h:IsLocation(LOCATION_TRASH) and h:GetFieldID()==fid) then return end
      if not Duel.CanPayEna(tp,"{U}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{U}{C}") then return end
      if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e3)
end
