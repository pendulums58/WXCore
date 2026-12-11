-- WXDi-CP01-043 コード２４３４　でびでび・でびる
-- 【出】《黒》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。あなたの場に《コード２４３４　鷹宮リオン》がある場合、代わりにターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
local RION=4509  -- 《コード２４３４　鷹宮リオン》
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.AddPower(e,tc,(Duel.GetMatchingGroup(function(x) return x:IsCardName(RION) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0) and -5000 or -2000)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
