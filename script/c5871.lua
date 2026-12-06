-- WXDi-P15-006 自由の記憶　解放者リル
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ターン１回》《赤》《無》：あなたのトラッシュから《ライズアイコン》を持つシグニ１枚を対象とし、それを場に出す。
-- 【起】《ゲーム１回》《赤×0》：あなたのトラッシュから＜解放派＞のシグニを２枚まで対象とし、それらをあなたの＜解放派＞のシグニ２体までの下に置く。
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
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 라이즈 조건은 지킨다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{R}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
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
