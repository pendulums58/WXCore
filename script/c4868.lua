-- WXDi-P00-038 コードアンシエンツ　パルテノ
-- 【常】：対戦相手のターンの間、このシグニが場を離れる場合、代わりにこれを裏向きにしてもよい。そうした場合、次の次のあなたのメインフェイズ開始時、これと同じシグニゾーンにシグニがない場合、これを表向きにし、対戦相手は手札を２枚捨てる。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《青》《青》を支払ってもよい。そうした場合、それをデッキの一番下に置く。
-- (2022-09-22 誤表記 수정: 【自】 → 【常】)
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대 턴 동안. 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다).
  -- 「場を離れる場合、代わりに」: 원인을 가리지 않는다(효과·배틀·룰. 코스트는 대신하지 않는다)
  aux.AddLeaveReplace(c,aux.Ability(id,0),function(e,x) s.flip(e:GetHandler()) end,function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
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
  -- 次の次のあなたのメインフェイズ開始時: 내 메인 페이즈 개시를 센다(추가 턴도 턴이다). 첫 번째 턴 번호를 기억하고 그 다음 것에서
  local first,done
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetCondition(function(e,p)
    if done or Duel.GetTurnPlayer()~=p then return false end
    first=first or Duel.GetTurnCount()
    return Duel.GetTurnCount()~=first
  end)
  e1:SetOperation(function(e,p)
    done=true
    if c:IsLocation(LOCATION_FACEDOWN) and Duel.OpenLayer(c) then aux.Discard(1-p,2) end
  end)
  Duel.RegisterEffect(e1,tp)
end
