-- WXDi-P06-082 羅星　マイクロスコピウム
-- 【出】：あなたのデッキの一番上のカードをトラッシュに置く。その後、この方法でレベル１のシグニがトラッシュに置かれた場合、《無》を支払ってもよい。そうした場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not x or Duel.SendToTrash(x,REASON_EFFECT)==0 or not (x:IsSigni() and x:CanBeLevel(1)) then return end
    if not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{C}") then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,-5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
