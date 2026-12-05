-- WXDi-P10-076 プリパラアイドル　東堂シオン
-- 【起】《無》《ダウン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたのトラッシュにある＜プリパラ＞のシグニ１枚につき－1000する。この効果は１５枚までしか適用されない。
local s,id=GetID()
function s.initial_effect(c)
  -- 15장까지(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("{C}")
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=math.min(15,Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_PRIPARA),tp,LOCATION_TRASH,0,nil):GetCount())
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,-1000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
