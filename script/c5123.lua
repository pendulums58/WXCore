-- WXDi-P04-008 MC.LION 3rdVerse-ALT
-- 【自】《ターン１回》：このルリグがアタックしたとき、あなたのデッキをシャッフルし一番上を公開する。それがレベル１のシグニの場合、カードを１枚引く。それが《ガードアイコン》を持つシグニの場合、対戦相手のライフクロス１枚をクラッシュする。
-- 【起】《ゲーム１回》《白×0》：対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCountLimit(1)
  -- 레벨 1이면 그 카드를 뽑는다. 레벨 1이고 《ガードアイコン》이면 둘 다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not x then return end
    local lv1=x:IsSigni() and x:GetLevel()==1
    local guard=x:IsSigni() and x:HasGuardIcon()
    if lv1 then Duel.Draw(tp,1) end
    if guard then Duel.Crush(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
