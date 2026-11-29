-- WXEX2-49 コードアンチ　ノーデンズ
-- 【常】：あなたの＜古代兵器＞のシグニは対戦相手の効果によって、能力を失わず新たに能力を得られない。
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを３枚トラッシュに置く。その後、この方法でトラッシュに置かれたカードの中からシグニ１枚を対象とし、それを手札に加えるか場に出す。
-- 【出】《黒》：このシグニをチアガールにする。
-- ライフバースト：あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 장(치어 존 포함)의 ＜古代兵器＞ 시그니만. 붙은 카드·아래 카드는 아니다(FAQ 1)
  for _,code in ipairs{EFFECT_NO_LOSE_ABILITY,EFFECT_NO_GAIN_ABILITY} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SZONE)
    e1:SetTargetRange(LOCATION_SZONE+LOCATION_CHEER,0)
    e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_KODAIHEIKI) end)
    e1:SetValue(1)  -- 「対戦相手の効果によって」
    c:RegisterEffect(e1)
  end
  -- 덱이 모자라면 있는 만큼(FAQ 4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.SendToTrash(g,REASON_EFFECT)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and g:IsContains(x) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if not tc then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{B}")
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
