-- WXEX2-38 コードドライブ　ファイヤーエンジン
-- 【ドライブ常】：このシグニはバニッシュされない。
-- 【ドライブ自】：このシグニがアタックしたとき、対戦相手のすべてのシグニをバニッシュする。
-- 【出】《赤》：あなたのデッキからレベル４以下の＜乗機＞のシグニを２枚まで探して場に出し、デッキをシャッフルする。
-- ライフバースト：対戦相手のシグニを、パワーの合計が10000以下になるように好きな数対象とし、それらをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【ドライブ常】 배틀·파워 0도(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_MOVE)
  e1:SetValue(NOMOVE_BANISH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():IsDrive() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e) return e:GetHandler():IsDrive() end)
  e2:SetOperation(function(e,tp) Duel.Banish(Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetEnaCost("{R}")
  e3:SetOperation(function(e,tp)
    local g=aux.Search(tp,function(x) return aux.ClassFilter(0,RACE_JOUKI)(x) and x:GetLevel()<=4 end,2)
    for x in g:Iter() do Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetSelectCheck(function(g)
      local sum=0
      for x in g:Iter() do sum=sum+x:GetPower() end
      return sum<=10000
    end)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,4,nil)
  end)
  e9:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
  end)
  c:RegisterEffect(e9)
end
