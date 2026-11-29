-- WXEX2-13 エルドラ×マークＶ　ＵＬＴＲＡ
-- 【自】《ターン１回》：あなたの＜水獣＞のシグニ１体がアタックしたとき、あなたのデッキから【ライフバースト】を持つカード１枚を探してチェックゾーンに置き、デッキをシャッフルする。そのカードのライフバーストを発動する。（その後、エナゾーンに置かれる）
-- 【出】：あなたのデッキからカード１枚を探してライフクロスに加え、デッキをシャッフルする。あなたのライフクロス１枚をクラッシュする。
-- 【起】《ターン１回》エクシード１：カードを２枚引く。
-- 【起】エクシード３：あなたの手札を１枚ライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:GetControler()==tp and aux.ClassFilter(0,RACE_SUIJU)(x) end)
  e1:SetOperation(function(e,tp)
    local x=aux.Search(tp,function(y) return y:IsLifeBurst() end,1):GetFirst()
    if x then Duel.SendToCheck(x,tp) end
    aux.ShuffleDeck(tp)
    -- 발동한 뒤 에나로: 라이프 버스트를 대기시키고 바로 에나에 둔다(근사)
    if x and x:IsLocation(LOCATION_CHECK) then
      Duel.FireLifeBurst(x,tp)
      Duel.SendToEna(x)
    end
  end)
  c:RegisterEffect(e1)
  -- 크러시한 카드의 라이프 버스트도 발동한다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local x=aux.Search(tp,nil,1):GetFirst()
    if x then Duel.SendToLife(x) end
    aux.ShuffleDeck(tp)
    Duel.Crush(tp,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1)
  e3:SetExceedCost(1)
  e3:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_LRIG)
  e4:SetExceedCost(3)
  e4:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),1,1):GetFirst()
    if x then Duel.SendToLife(x) end
  end)
  c:RegisterEffect(e4)
end
