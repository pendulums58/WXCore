-- WX25-P1-082 幻怪　ケルピー
-- 【自】：あなたのターン終了時、このターンにあなたがアーツを使用していた場合、あなたのデッキの一番上を公開する。そのカードが＜怪異＞のシグニの場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local t1=Effect.CreateEffect(c)
  t1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  t1:SetDescription(aux.Ability(id,0))
  t1:SetCode(EVENT_TURN_END)
  t1:SetRange(LOCATION_SIGNI)
  t1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetArtsUsedCount(tp)>0 end)
  t1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsSigni() and x:IsClass(0,RACE_KAII) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(t1)
end
