-- WXDi-P14-055 コードアート　ララ・ルー//フェゾーネ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが赤の場合、対戦相手のパワー5000以下のシグニ１体を対象とし、手札から赤のカードを１枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 혼자여도 조건을 채운다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local red=function(x) return x:IsColor(COLOR_RED) end
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(red,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,red),REASON_EFFECT+REASON_DISCARD)>0 and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
