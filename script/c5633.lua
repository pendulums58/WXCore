-- WXDi-P12-006 未開の巫女　ユキ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《ディソナアイコン》のシグニが２体以上ある場合、以下の２つから１つを選ぶ。①対戦相手のレベル１のシグニ１体を対象とし、それを手札に戻す。②対戦相手のシグニ１体を対象とし、このターン終了時、それをデッキの一番下に置く。
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【起】エクシード４：【シグニバリア】１つを得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 조건은 발동할 때만 본다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()>=2
  end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
      return
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if not tc then return end
    -- 「このターン終了時」: 그때 같은 객체로 장에 있으면
    local fid=tc:GetFieldID()
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetCode(EVENT_TURN_END)
    g:SetCountLimit(1)
    g:SetOperation(function()
      if tc:GetFieldID()==fid and tc:IsLocation(LOCATION_SZONE) then Duel.SendToDeckBottom(tc,false) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,nil,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  -- 어시스트 루리그 아래 카드로도 낼 수 있다(FAQ 7)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetOperation(function(e,tp) Duel.GainBarrier(tp,0) end)
  c:RegisterEffect(e3)
end
