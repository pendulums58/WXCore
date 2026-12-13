-- WXDi-P00-038 コードアンシエンツ　パルテノ
-- 【常】：対戦相手のターンの間、このシグニが場を離れる場合、代わりにこれを裏向きにしてもよい。そうした場合、次の次のあなたのメインフェイズ開始時、これと同じシグニゾーンにシグニがない場合、これを表向きにし、対戦相手は手札を２枚捨てる。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《青》《青》を支払ってもよい。そうした場合、それをデッキの一番下に置く。
-- (2022-09-22 誤表記 수정: 【自】 → 【常】)
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대 턴 동안. 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다).
  -- 근사: 바니시는 EFFECT_BANISH_REPLACE, 그 밖에는 상대 효과로 옮길 때(aux.LeaveGuard)만 대신한다. 룰·코스트로 떠나는 것은 대신하지 않는다
  local con=function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_BANISH_REPLACE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(con)
  e1:SetOperation(function(e,tp,eg) s.flip(e:GetHandler()) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_LEAVE_GUARD)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(con)
  c:RegisterEffect(e2)
  aux.LEAVE_GUARD_OPS[id]=function(ge,x) s.flip(ge:GetHandler()) end
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{U}{U}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{U}{U}") then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e3)
end
function s.flip(c)
  local tp,z=c:GetControler(),c:GetZone()
  if not Duel.SetLayer(c,LAYER_FACEDOWN,tp,z) then return end
  -- 次の次のあなたのメインフェイズ開始時: 지금은 상대 턴이라 두 번 뒤의 내 턴(추가 턴은 세지 않는 근사)
  local now=Duel.GetTurnCount()
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetCondition(function(e,p) return Duel.GetTurnPlayer()==p and Duel.GetTurnCount()==now+3 end)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,p)
    if c:IsLocation(LOCATION_FACEDOWN) and Duel.OpenLayer(c) then aux.Discard(1-p,2) end
  end)
  Duel.RegisterEffect(e1,tp)
end
