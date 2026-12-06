-- WX24-P3-026 回想の階層　アン＝サード
-- 【自】：あなたのメインフェイズ開始時、あなたの＜美巧＞のシグニを１体まで対象とし、それを手札に戻す。その後、この方法で手札に移動したシグニのレベル以下の対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。
-- 【起】《ゲーム１回》アイディール《緑×0》：【ルリグバリア】１つを得る。次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 손에 가지 않았으면 레벨을 볼 수 없다(FAQ 3). 에나에 두기는 바니시가 아니다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_BIKOU),tp,LOCATION_SIGNI,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) then return end
    Duel.SendToHand(x)
    if not x:IsLocation(LOCATION_HAND) then return end
    local lv=x:GetLevel()
    local o=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetLevel()<=lv end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if o then Duel.SendToEna(o) end
  end)
  c:RegisterEffect(e1)
  -- [まで] 처리할 때 장에 있는 시그니만(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    Duel.GainBarrier(tp,1,1)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(3000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e2)
end
