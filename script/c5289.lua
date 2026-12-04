-- WXDi-P06-038 翠美姫　アン//メモリア
-- 【自】《ターン１回》：あなたのエナゾーンから効果によってカード１枚が他の領域に移動したとき、【エナチャージ１】をする。
-- 【出】《白》：次の対戦相手のターン終了時まで、このシグニのパワーを＋2000し、このシグニは【シャドウ（レベル３以上のシグニ）】を得る。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②カードを１枚引く。
local s,id=GetID()
s.used={}  -- 《ターン１回》: 이벤트가 여러 개라 이 시그니의 객체·턴으로 센다
function s.initial_effect(c)
  -- 2장이 옮겨져도 한 번(FAQ 1). 자신이 에나에서 장에 나와도(FAQ 3). 근사: 패·트래시·장으로 옮겨진 경우
  for _,code in ipairs{EVENT_TO_HAND,EVENT_TO_TRASH,EVENT_ON_PLAY} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
      local x=eg:GetFirst()
      local key=e:GetHandler():GetFieldID()
      return s.used[key]~=Duel.GetTurnCount() and r&REASON_EFFECT~=0 and r&REASON_COST==0 and x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_ENA)
    end)
    e1:SetOperation(function(e,tp)
      s.used[e:GetHandler():GetFieldID()]=Duel.GetTurnCount()
      Duel.EnaCharge(tp,1)
    end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 다음 상대 턴 종료 시까지. 라이프 버스트도 막는다(FAQ 2)
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(2000)
    e1:SetReset(RESET_PHASE+PHASE_END,n)
    h:GrantEffect(e1)
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetCode(EFFECT_SHADOW)
    e2:SetValue(function(e3,x) return x and x:IsSigni() and x:GetLevel()>=3 end)
    e2:SetReset(RESET_PHASE+PHASE_END,n)
    h:GrantEffect(e2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e3)
end
