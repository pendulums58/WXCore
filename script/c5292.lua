-- WXDi-P06-043 聖天　マルティエル
-- 【出】：対戦相手のトラッシュからカード１枚を対象とし、それをデッキの一番下に置く。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 강제(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_TRASH,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(Group.CreateGroup(tc),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp) s.LookPickPlace(tp,3,Card.IsSigni,id) end)
  c:RegisterEffect(e2)
end
-- 「デッキの上からカードをｎ枚見る。その中から…１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く」. 선택지는 str base, base+1
function s.LookPickPlace(tp,n,filter,id,base)
  base=base or 0
  local g=Duel.GetDecktopGroup(tp,n)
  if g:GetCount()==0 then return end
  Duel.ConfirmCards(tp,g)
  local pick=Duel.SelectCards(tp,g:Filter(filter,nil),0,1):GetFirst()
  if pick then
    Duel.RevealCards(Group.CreateGroup(pick))
    if Duel.SelectOption(tp,pick,aux.Stringid(id,base),aux.Stringid(id,base+1))==0 then Duel.SendToHand(pick) else Duel.PutOnField(pick,tp) end
  end
  local rest=g:Filter(function(x) return x~=pick and x:IsLocation(LOCATION_MDECK) end,nil)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
end
