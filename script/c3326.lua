-- WXDi-P09-043 翠美姫　コンテンポラ
-- 【常】《相手ターン》：あなたのシグニは【シャドウ（レベル１）】と【シャドウ（レベル２）】を得る。
-- 【自】：このカードが対戦相手の効果によっていずれかの領域からトラッシュに置かれたとき、《無》を支払ってもよい。そうした場合、このシグニをトラッシュから手札に加える。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 레벨 1·2의 시그니·루리그와 그 라이프 버스트(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,x) return x and (x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and (x:GetLevel()==1 or x:GetLevel()==2) end)
  c:RegisterEffect(e1)
  -- 코스트·룰 처리(리프레시·파워 0)·배틀은 아니다(FAQ 5·6·8). 덱·패에서도(FAQ 3·4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return rp~=tp and r&REASON_EFFECT~=0 and r&(REASON_COST+REASON_RULE)==0 end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_TRASH) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{C}") then return end
    Duel.SendToHand(h)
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
    if e:GetLabel()==1 then Duel.EnaCharge(tp,1) else aux.BanishOp(e,tp) end
  end)
  c:RegisterEffect(e3)
end
