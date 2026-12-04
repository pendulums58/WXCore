-- WXDi-P07-090 凶天　タナトス
-- 【出】《黒》：対戦相手のシグニ１体を対象とし、あなたのトラッシュからそれぞれレベルの異なる＜天使＞のシグニ３枚をデッキに加えてシャッフルする。そうした場合、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 3장을 채울 수 없으면 1장도 넣지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_TRASH,0,nil)
    local lv={}
    local n=0
    for x in g:Iter() do if not lv[x:GetLevel()] then lv[x:GetLevel()]=true n=n+1 end end
    if n<3 then return end
    Duel.SetSelectCheck(aux.DistinctLevels)
    local sg=Duel.SelectCards(tp,g,3,3)
    if sg:GetCount()<3 then return end
    Duel.SendToDeckShuffle(sg,tp)
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
