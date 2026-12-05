-- WXDi-P09-078 羅菌　オイゴナ
-- 【自】：あなたの《羅菌姫　ナナシ//メモリア》１体が場に出たとき、《無》を支払ってもよい。そうした場合、場にあるこのシグニをそのシグニの下に置く。
-- 【出】手札から黒のカードを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- ナナシ//メモリア는 빈 존에 나온다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()==tp and x:IsCardName(5484)
  end)
  e1:SetOperation(function(e,tp,eg)
    local h,x=e:GetHandler(),eg:GetFirst()
    if not (h:IsLocation(LOCATION_SZONE) and x:IsLocation(LOCATION_SZONE)) then return end
    if not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{C}") then return end
    Duel.PutUnder(x,h)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(aux.DiscardCost(1,function(x) return x:IsColor(COLOR_BLACK) end))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-3000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
