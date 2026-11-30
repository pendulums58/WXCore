-- WXEX2-60 弩炎　フレイスロ通信兵
-- 【常】：このシグニがバニッシュされる場合、代わりにあなたの他の＜ウェポン＞のシグニ１体をバニッシュしてもよい。
-- 【自】《ターン１回》：このシグニがアタックしたとき、あなたの他の＜ウェポン＞のシグニ１体を対象とし、それをアップする。
-- 【出】《赤》：このシグニをチアガールにする。
-- ライフバースト：あなたのトラッシュから＜ウェポン＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
s.weapon=aux.ClassFilter(0,RACE_WEAPON)
function s.initial_effect(c)
  -- [の間] 【常】 バニッシュされる場合、代わりに他の＜ウェポン＞のシグニ１体をバニッシュしてもよい(배틀·룰 처리도, FAQ 3. 같이 바니시되는 것도, FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_BANISH_REPLACE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x) return Duel.GetMatchingGroup(s.weapon,x:GetControler(),LOCATION_SZONE,0,x):GetCount()>0 end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    Duel.Banish(Duel.SelectCards(tp,Duel.GetMatchingGroup(s.weapon,tp,LOCATION_SZONE,0,x),1,1))
  end)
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
