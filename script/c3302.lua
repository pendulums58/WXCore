-- WXDi-P08-062 コードメイズ　ウムル//メモリア
-- 【出】：あなたのデッキの一番上を見る。そのカードをデッキの一番下に置いてもよい。
-- 【起】このシグニを場からデッキの一番下に置く：あなたのデッキの一番上を公開する。そのカードが《コードメイズ　ウムル//メモリア》以外のシグニの場合、そのシグニを場に出してもよい。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    if Duel.SelectYesNo(tp) then Duel.SendToDeckBottom(g,false) end
  end)
  c:RegisterEffect(e1)
  -- 빈 존 어디든, 【ライズ】도 조건을 채우면(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SendToDeckBottom(Group.CreateGroup(e:GetHandler()),false)
  end)
  e2:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsSigni() and not x:IsCardName(id) and Duel.SelectYesNo(tp) then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp) s.LookPickPlace(tp,3,Card.IsSigni,id,0) end)
  c:RegisterEffect(e3)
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
