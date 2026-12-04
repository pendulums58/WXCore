-- WXDi-P06-040 凶天姫　タマ//メモリア
-- 【常】：あなたのトラッシュにカードが１０枚以上あるかぎり、このシグニのパワーは＋3000され、このシグニは【シャドウ（レベル２以下のシグニ）】を得る。
-- 【常】：あなたの、場とエナゾーンにあるシグニは追加で黒を得る。
-- 【自】《ターン１回》：あなたのメインフェイズ以外であなたの黒のシグニ１体が場を離れたとき、対戦相手のデッキの上からカードを２枚トラッシュに置く。
-- ライフバースト：対戦相手のレベル２以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  for _,code in ipairs{EFFECT_UPDATE_POWER,EFFECT_SHADOW} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()>=10 end)
    if code==EFFECT_UPDATE_POWER then e1:SetValue(3000) else e1:SetValue(function(e,x) return x and x:IsSigni() and x:GetLevel()<=2 end) end
    c:RegisterEffect(e1)
  end
  -- [の間] 【常】 에나의 흑으로 《黒》를 낼 수 있다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_ADD_COLOR)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SZONE+LOCATION_ENA,0)
  e2:SetTarget(function(e,x) return x:IsSigni() end)
  e2:SetValue(COLOR_BLACK)
  c:RegisterEffect(e2)
  -- 이 시그니 자신이 떠나도(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_LEAVE_FIELD)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x~=e:GetHandler() and x:IsSigni() and x:GetPreviousControler()==tp and x:IsColor(COLOR_BLACK) and not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e4:SetDescription(aux.Ability(id,2))
  e4:SetCode(EVENT_LEAVE_FIELD)
  e4:SetCountLimit(1)
  e4:SetCondition(function(e,tp) return not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN) end)
  e4:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e4)
  local e5=Effect.CreateEffect(c)
  e5:SetType(EFFECT_TYPE_LIFEBURST)
  e5:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e5:SetOperation(aux.BanishOp)
  c:RegisterEffect(e5)
end
