-- WXDi-P06-079 アイン＝ハナレ//メモリア
-- 【起】《ダウン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－1000する。あなたのトラッシュにカードが１５枚以上ある場合、代わりにターン終了時まで、それのパワーを－3000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local v=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()>=15 and -3000 or -1000
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,v) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
