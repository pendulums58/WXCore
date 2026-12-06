-- WXDi-P13-045 幻水姫　アキノ//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー8000以下のシグニ１体を対象とし、手札から《ディソナアイコン》のカードを１枚捨ててもよい。そうした場合、それを手札に戻す。
-- ②対戦相手のシグニ１体を対象とし、手札から《ガードアイコン》を持つシグニを１枚捨ててもよい。そうした場合、それを手札に戻す。
-- 【起】《無》：このターン、対戦相手のシグニがバニッシュされる場合、エナゾーンに置かれる代わりに手札に戻される。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and (m==1 or x:GetPower()<=8000) end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local f=e:GetLabel()==0 and function(x) return x:IsSetCard(SET_DISSONA) end or function(x) return x:IsSigni() and x:HasGuardIcon() end
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,f),REASON_EFFECT+REASON_DISCARD)>0 and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- 놓이는 곳만 바뀐다: 「バニッシュされたとき」는 발동한다(FAQ 1).
  -- 다른 대체(《コードメイズ　オオカソ//ディソナ》 등)와 겹치면 바니시되는 쪽이 먼저 적용할 것을 고른다(FAQ 2, 코어)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    -- [の間] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetTargetRange(0,LOCATION_SZONE)
    e1:SetTarget(function(e3,x) return x:IsSigni() end)
    e1:SetValue(function(e3,x,from,to,r) if r&REASON_BANISH~=0 and to==LOCATION_ENA then return LOCATION_HAND end end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
