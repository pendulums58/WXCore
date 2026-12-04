-- WXDi-P04-070 EXCHANGE
-- 対戦相手の手札を１枚見ないで選び、捨てさせる。その後、あなたのトラッシュからこの方法で捨てられたシグニと同じレベルの《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。
-- ライフバースト：どちらか１つを選ぶ。①カードを２枚引く。②あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 스펠을 버리게 했으면 넣을 수 없다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local x=s.Blind(tp,1):GetFirst()
    if not (x and x:IsSigni()) then return end
    local lv=x:GetLevel()
    local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and not y:HasGuardIcon() and y:GetLevel()==lv end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    if e:GetLabel()==0 then Duel.Draw(tp,2) return end
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.SendToHand(tc) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
-- 「対戦相手の手札をＮ枚見ないで選び、捨てさせる」: 버린 묶음
function s.Blind(tp,n)
  local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
  local k=math.min(n,h:GetCount())
  if k==0 then return Group.CreateGroup() end
  local g=Duel.SelectCards(tp,h,k,k)
  Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
  return g
end
