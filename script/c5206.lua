-- WXDi-P05-016 奏叫の鍵主　ウムル＝トレ
-- 【自】：あなたのアタックフェイズ開始時、あなたのシグニ２体を対象とし、それらの場所を入れ替えてもよい。
-- 【出】：対戦相手の手札を見て１枚選び、デッキの一番下に置く。
-- 【起】《ゲーム１回》《青×0》：対戦相手のシグニゾーン１つに【ハスターリク】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 2체를 대상으로 하지 못하면 아무것도 하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):GetCount()>=2 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,2,2,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    local a=g:GetFirst()
    Duel.SwapSigni(a,g:Filter(function(x) return x~=a end,nil):GetFirst())
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    Duel.ConfirmCards(tp,h)
    Duel.SendToDeckBottom(Duel.SelectCards(tp,h,1,1),false)
  end)
  c:RegisterEffect(e2)
  -- 이미 시그니나 다른 카드가 있는 존에도 놓는다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local z=Duel.SelectZone(tp,Duel.GetSigniZones(1-tp))
    if z and Duel.PlaceHastur(z) then s.hastur(e,tp,z) end
  end)
  c:RegisterEffect(e3)
end
-- 【ハスターリク】(WXDi-P05-TK01A)의 【自】: 놓은 플레이어의 아タック 페이즈 개시 시, 상대가 패 1장을 버리거나 《無》를 내지 않으면 그 존의 시그니를 바니시(놓은 쪽의 효과, FAQ 1·2)
function s.hastur(e,tp,z)
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Stringid(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetCondition(function() return Duel.GetTurnPlayer()==tp and Duel.GetHastur(z)>0 end)
  e1:SetOperation(function()
    local x=Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetZone()==z end,tp,0,LOCATION_SIGNI,nil):GetFirst()
    if not x then return end
    local p=1-tp
    local hand=Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>0
    local pay=Duel.CanPayEna(p,"{C}")
    local m=2
    if hand and pay then m=Duel.SelectOption(p,aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))
    elseif hand then m=Duel.SelectOption(p,aux.Stringid(id,1),aux.Stringid(id,3))==0 and 0 or 2
    elseif pay then m=Duel.SelectOption(p,aux.Stringid(id,2),aux.Stringid(id,3))==0 and 1 or 2 end
    if m==0 and aux.Discard(p,1)>0 then return end
    if m==1 and Duel.PayEna(p,"{C}") then return end
    Duel.Banish(x)
  end)
  Duel.RegisterEffect(e1,tp)
end
