-- WXDi-P13-008 コード・ピルルク・極
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが《ディソナアイコン》の場合、あなたのトラッシュから《ディソナアイコン》のスペル１枚を対象とし、それを使用してもよい。（コストは支払う）
-- 【出】：カードを３枚引き、手札を２枚捨てる。
-- 【起】エクシード４：ターン終了時まで、このルリグは「【自】：あなたが《ディソナアイコン》のスペルを使用したとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－4000する。」を得る。
local s,id=GetID()
-- 「あなたの場にあるすべてのシグニが《ディソナアイコン》」: 1체 이상, 모두(FAQ 1)
function s.all(tp)
  local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not x:IsSetCard(SET_DISSONA) end,nil):GetCount()==0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.all(tp) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_SPELL) and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  -- 코스트는 낸다. 이렇게 쓴 스펠도 「このターンにスペルを使用していた」가 된다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.SelectYesNo(tp) then Duel.UseFree(tc,tp,true) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_USE_CARD)
    g:SetRange(LOCATION_LRIG)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetCondition(function(e2,tp2,eg,ep) local x=eg:GetFirst() return ep==tp2 and x:IsType(TYPE_SPELL) and x:IsSetCard(SET_DISSONA) end)
    g:SetTarget(function(e2,tp2,eg2,ep2,ev2,re2,r2,rp2,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    g:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then aux.AddPower(e2,tc,-4000) end  -- [まで] ターン終了時まで
    end)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
