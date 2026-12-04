-- WXDi-P04-081 幻蟲　カミキリムシ
-- 【出】：あなたの場に、シグニに付いているカードかシグニの下に置かれているカードがある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－1000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- 뒷면으로 놓인 카드(パルテノ 등)는 아래 카드가 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local any=Duel.GetMatchingGroup(function(x) return x:IsSigni() and (x:GetAttachedGroup():GetCount()>0 or x:GetUnderGroup():GetCount()>0) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
    if any then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-1000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
