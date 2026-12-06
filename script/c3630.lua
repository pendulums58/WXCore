-- WX24-P4-050 轟砲　ハウザー
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー8000以下のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをバニッシュする。
-- 【起】《ダウン》：このターン、次にこのシグニの効果によって対戦相手のシグニ１体がバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)==1 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このターン、次に」 이 시그니의 효과로 바니시되는 상대 시그니
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(0,LOCATION_SIGNI)
    e1:SetValue(function(e3,x,from,to,r)
      if r&REASON_BANISH~=0 and r&REASON_EFFECT~=0 and to==LOCATION_ENA and Duel.GetBanisher()==h then return LOCATION_TRASH end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
