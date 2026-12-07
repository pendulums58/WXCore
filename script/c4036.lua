-- WX25-P2-072 コードアート　Hットサンドメーカー
-- 【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①あなたの場に他の＜電機＞のシグニがある場合、対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②このシグニが覚醒状態の場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local h,m=e:GetHandler(),nil
    if e:GetLabel()==0 then
      if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_SIGNI,0,h):GetCount()>0 then m=2000 end
    elseif h:IsAwakened() then m=8000 end
    if m then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
