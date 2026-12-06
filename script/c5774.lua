-- WXDi-P13-085 幻蟲　ミヤマ//ディソナ
-- 【自】《ターン１回》：あなたの《ディソナアイコン》のカードの効果によって対戦相手のデッキからカードが１枚以上トラッシュに置かれたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- 효과 하나로 상대 덱에서 1장 이상 트래시에 놓였을 때 한 번. 그 효과가 내 《ディソナアイコン》 카드의 것
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DECK_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local src=re and re:GetHandler()
    return rp==tp and src~=nil and src:IsSetCard(SET_DISSONA) and eg:Filter(function(x) return x:GetOwner()~=tp end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-2000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
