-- WXEX2-60 弩炎　フレイスロ通信兵
-- 【常】：このシグニがバニッシュされる場合、代わりにあなたの他の＜ウェポン＞のシグニ１体をバニッシュしてもよい。
-- 【自】《ターン１回》：このシグニがアタックしたとき、あなたの他の＜ウェポン＞のシグニ１体を対象とし、それをアップする。
-- 【出】《赤》：このシグニをチアガールにする。
-- ライフバースト：あなたのトラッシュから＜ウェポン＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
s.weapon=aux.ClassFilter(0,RACE_WEAPON)
-- 【常】 「このシグニがバニッシュされる場合、代わりにあなたの他の＜ウェポン＞のシグニ１体をバニッシュしてもよい」:
-- 효과의 바니시만(배틀·파워 0 룰 처리는 아직. FAQ 3). 같이 바니시되는 다른 ＜ウェポン＞을 대신해도 된다(FAQ 2)
aux.BANISH_SUBST[id]=function(c,raw)
  local p=c:GetControler()
  local g=Duel.GetMatchingGroup(s.weapon,p,LOCATION_SZONE,0,c)
  if g:GetCount()==0 or not Duel.SelectYesNo(p,c,aux.Ability(id,0)) then return false end
  local x=Duel.SelectCards(p,g,1,1)
  raw(x)
  return true
end
function s.initial_effect(c)
  -- [の間] 【常】 분류용 표시(대체는 위 aux.BANISH_SUBST)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.weapon,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Up(tc) end
  end)
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{R}")
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.weapon,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e9)
end
