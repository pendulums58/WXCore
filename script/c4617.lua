-- WXDi-CP02-072 剣先ツルギ
-- 【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、手札から＜ブルアカ＞のカードを１枚捨ててもよい。そうした場合、それを手札に加える。
-- 【絆常】：対戦相手のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。②カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler()
      and Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()>0
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()==0 then return end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,ba),REASON_EFFECT+REASON_DISCARD)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_MOVE_REDIRECT)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(0,LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(function(e,x,from,to,r)
    if r&REASON_BATTLE~=0 then return aux.REDIRECT.KILL_TO_TRASH(e,x,from,to,r) end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsDown() end,tp,0,LOCATION_SIGNI,nil)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      if g:GetCount()>0 then Duel.SendToHand(Duel.SelectCards(tp,g,1,1)) end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
