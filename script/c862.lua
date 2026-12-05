-- WXDi-P11-052 小装　ミカムネ
-- 【自】：あなたのターン終了時、このシグニがアップ状態の場合、あなたのデッキの一番上を公開する。そのカードが＜アーム＞か＜ウェポン＞のシグニの場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 같은 때의 「すべてのシグニをアップする」를 먼저 처리하면 된다(FAQ 1). 발동할 때 업인지 본다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SZONE) and h:IsUp()) then return end
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsSigni() and (x:IsClass(0,RACE_ARM) or x:IsClass(0,RACE_WEAPON)) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
