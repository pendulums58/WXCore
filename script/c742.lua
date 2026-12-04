-- WXDi-P07-041 羅星姫　カーニバル//メモリア
-- 【出】《赤》《コインアイコン》《コインアイコン》《コインアイコン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それを《サーバント ＺＥＲＯ》にする。（《サーバント　ＺＥＲＯ》はレベル１、＜精元＞、パワー1000、無色で能力を持たないシグニである）
-- 【起】《ターン１回》《赤×0》：【　　】アイコンを持たないシグニ１体を対象とする。このシグニに付いているすべてのカードと、下に置かれているすべてのカードをトラッシュに置く。ターン終了時まで、このシグニはそれと同じカードになる。（【ライズ】と【ハーモニー】は【　　】に含まれる）
local s,id=GetID()
function s.initial_effect(c)
  -- [まで] ターン終了時まで. 받던 수정·얻은 능력은 이어받지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{R}")
  e1:SetCoinCost(3)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.BecomeCopy(tc,aux.SERVANT_ZERO,RESET_PHASE+PHASE_END) end
  end)
  c:RegisterEffect(e1)
  -- 【　　】 = 【ライズ】·【ハーモニー】·【出現条件】(【レイヤー】는 아니다, FAQ 4). 대상이 받은 효과는 이어받지 않는다(FAQ 6). 붙은·아래 카드가 없어도 쓴다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasRiseIcon() and not x:IsType(TYPE_RESONA) and not aux.HARMONY[x:GetCode()] end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local tc=Duel.GetFirstTarget()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local g=h:GetAttachedGroup()
    g:Merge(h:GetUnderGroup())
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    if tc and tc:IsRelateToEffect(e) then Duel.BecomeCopy(h,tc:GetCode(),RESET_PHASE+PHASE_END) end
  end)
  c:RegisterEffect(e2)
end
