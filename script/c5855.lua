-- WXDi-P14-086 電音部　大賀ルキア
-- 【自】：このシグニがアタックしたとき、手札から＜電音部＞のシグニを１枚捨ててもよい。そうした場合、対戦相手は手札を１枚捨てる。
-- 【自】：あなたの＜電音部＞のシグニの効果によってこのカードが捨てられたとき、《無》を支払ってもよい。そうした場合、カードを１枚引く。
-- ライフバースト：カードを３枚引き、手札を１枚捨てる。
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  -- 한 번에 1장만(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if not (Duel.GetMatchingGroup(s.denon,tp,LOCATION_HAND,0,nil):GetCount()>0) or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,s.denon),REASON_EFFECT+REASON_DISCARD)>0 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 위의 자동 능력으로 패의 이 카드를 버려도 발동한다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local h=e:GetHandler()
    local src=re and re:GetHandler()
    return rp==h:GetOwner() and r&REASON_DISCARD~=0 and r&REASON_EFFECT~=0 and h:IsPreviousLocation(LOCATION_HAND)
      and src~=nil and s.denon(src)
  end)
  e2:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e3)
end
