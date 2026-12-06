-- WXDi-P15-089 羅星　ホーキング
-- 【自】：あなたのアタックフェイズ開始時、あなたのデッキの一番上を公開する。その後、そのカードがレベル１のシグニの場合、対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
-- ライフバースト：手札を１枚捨て、カードを３枚引く。（手札を捨てられなくてもカードを引ける）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not (x and aux.IsLevelSigni(x,1)) then return end
    local col=aux.CenterColor(1-tp)
    local tc=Duel.SelectTarget(tp,function(y) return y:GetColor()&col==0 end,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
    if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    aux.Discard(tp,1)
    Duel.Draw(tp,3)
  end)
  c:RegisterEffect(e2)
end
