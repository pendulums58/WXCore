-- WX21-Re04 リヴァイバル・エクシード
-- 対戦相手のターンの間、このカードの使用コストは《無》《無》《無》になる。
-- あなたのルリグのエクシードの値が３以下の能力１つをコストを支払わずに使用する。（使用タイミングを無視する）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base) if Duel.GetTurnPlayer()~=tp then return "{C}{C}{C}" end return base end)
  -- 내 루리그의 エクシード 3 이하 능력 하나를 코스트 없이(사용 타이밍 무시. 《ターン１回》는 지킨다, FAQ 3. 늘어난 코스트는 낸다, FAQ 5)
  e1:SetOperation(function(e,tp) Duel.UseExceedFree(tp,nil,3) end)
  c:RegisterEffect(e1)
end
