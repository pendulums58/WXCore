-- WXK11-022 コードラビラント　クイン
-- 【自】《ターン１回》：他のシグニ１体がアタックしたとき、あなたのすべてのシグニを好きなように配置し直す。
-- 【自】：このシグニが対戦相手のシグニとバトルしたとき、その対戦相手のシグニをデッキの一番下に置く。カードを１枚引く。
-- ライフバースト：あなたのデッキからレベル３以下のシグニ１枚を探して公開し手札に加えるか場に出し、デッキをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  -- 어느 플레이어의 시그니든, 강제(배치를 안 바꿔도 발동한 것, FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x~=e:GetHandler() and x:IsSigni() end)
  e1:SetOperation(function(e,tp) Duel.Rearrange(tp,tp,false) end)
  c:RegisterEffect(e1)
  -- 배틀이 정해졌을 때 처리하고 그 뒤 배틀한다(FAQ 3). 뽑는 것은 이 시그니 쪽(FAQ 4). 트리거한 뒤 떠나도 처리(FAQ 5)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BATTLE)
  e2:SetCondition(function(e,tp) local x=Duel.GetBattleOpponent() return x and x:GetControler()~=tp end)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetBattleOpponent()
    if x and x:IsLocation(LOCATION_SZONE) then Duel.SendToDeckBottom(x,false) end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,function(y) return y:IsSigni() and y:IsLevelBetween(0,3) end,1):GetFirst()
    if x then
      Duel.RevealCards(Group.CreateGroup(x))
      if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 or not Duel.PutOnField(x,tp) then Duel.SendToHand(x) end
    end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
end
