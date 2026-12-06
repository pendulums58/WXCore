-- WX24-P3-087 凶魔　グリムヒルド
-- 【自】《自分ターン》《ターン１回》：あなたの＜悪魔＞のシグニの効果によってデッキからカード１枚がトラッシュに置かれたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 2장 이상이어도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DECK_TO_TRASH)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetTurnPlayer()~=tp or rp~=tp or not re then return false end
    local src=re:GetHandler()
    return src and src:IsSigni() and src:IsClass(0,RACE_AKUMA) and eg:Filter(function(x) return x:GetOwner()==tp end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-2000) end
  end)
  c:RegisterEffect(e1)
end
