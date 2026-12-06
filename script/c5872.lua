-- WXDi-P15-007 解放者エルドラ×マークν
-- 【出】：カードを２枚引く。
-- 【起】《ターン１回》《青×0》：カードを１枚引くか【エナチャージ１】をする。この能力はあなたの場にあるシグニの下にカードが合計２枚以上ある場合にしか使用できない。
-- 【起】《ゲーム１回》《青×0》：あなたのトラッシュから＜解放派＞のシグニを２枚まで対象とし、それらをあなたの＜解放派＞のシグニ２体までの下に置く。
local s,id=GetID()
-- 트래시의 ＜解放派＞ 시그니를 2장까지 골라 내 ＜解放派＞ 시그니(2체까지)의 아래에. 1체에 2장도, 2체에 1장씩도(FAQ)
function s.under2(e,tp)
  local f=aux.ClassFilter(SYS_KAIHOUHA,0)
  if Duel.GetMatchingGroup(f,tp,LOCATION_SIGNI,0,nil):GetCount()==0 then return end
  local g=Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,0,2,nil):Filter(function(x) return x:IsRelateToEffect(e) end,nil)
  for x in g:Iter() do
    local h=Duel.SelectCards(tp,Duel.GetMatchingGroup(f,tp,LOCATION_SIGNI,0,nil),1,1):GetFirst()
    if h and x:IsLocation(LOCATION_TRASH) then Duel.PutUnder(h,x) end
  end
end
-- 내 시그니 아래의 카드 합계(뒷면으로 붙은 카드는 세지 않는다, FAQ 1)
function s.unders(tp)
  local n=0
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do n=n+x:GetUnderGroup():GetCount() end
  return n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp) return s.unders(tp)>=2 end)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(s.under2)
  c:RegisterEffect(e3)
end
