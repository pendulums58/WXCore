-- WXEX2-28 極槍　グングニレ
-- 【常】：あなたの＜ウェポン＞のシグニ１体が対戦相手の効果によって場を離れる場合、代わりにアップ状態のこのシグニをダウンしてもよい。
-- 【出】《白》：このシグニをチアガールにする。
-- 【起】《ターン１回》《赤》：あなたのデッキから＜ウェポン＞のシグニ１枚を探して場に出す。その後、あなたのデッキからそれよりレベルの高い＜ウェポン＞のシグニ１枚を探して場に出し、デッキをシャッフルする。
-- ライフバースト：あなたのトラッシュから＜ウェポン＞のシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
s.weapon=aux.ClassFilter(0,RACE_WEAPON)
-- 「代わりにアップ状態のこのシグニをダウンしてもよい」
aux.LEAVE_GUARD_OPS[id]=function(ge,c) Duel.Down(ge:GetHandler()) end
function s.initial_effect(c)
  -- [の間] 【常】 한 번에 하나만 지킨다(FAQ 2). 룰 처리의 파워 0은 아니다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return s.weapon(x) end)
  e1:SetCondition(function(e) return e:GetHandler():IsUp() end)
  e1:SetValue(0)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
  -- 두 번째는 첫째 위에 【ライズ】로 내도 된다(FAQ 4). 찾지 않아도 된다(FAQ 5)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{R}")
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,s.weapon,1):GetFirst()
    if x then
      Duel.PutOnField(x,tp)
      local lv=x:GetLevel()
      local y=aux.Search(tp,function(w) return s.weapon(w) and w:GetLevel()>lv end,1):GetFirst()
      if y then Duel.PutOnField(y,tp) end
    end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.weapon,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e9:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
