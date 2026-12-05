-- WXDi-P11-079 幻光蟲　ヘイケ
-- 【起】《黒》《黒》このシグニを場からトラッシュに置く：カードが付いているか下にカードがある対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。
-- （【チャーム】や【アクセ】、【ソウル】はシグニに付く）
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- 뒷면으로 장에 놓인 카드는 「下にある」 카드가 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("{B}{B}")
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SendToTrash(e:GetHandler(),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:GetAttachedGroup():GetCount()>0 or x:GetUnderGroup():GetCount()>0) end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-15000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
