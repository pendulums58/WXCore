-- WXDi-P02-039 幻獣神　バッファロー
-- 【自】：あなたの他の＜地獣＞のシグニ１体が場に出たとき、ターン終了時まで、そのシグニとこのシグニのパワーをそれぞれ＋4000する。
-- 【自】：あなたのアタックフェイズ開始時、ターン終了時まで、あなたのパワー20000以上のすべてのシグニは「【自】：このシグニがアタックしたとき、正面のパワー12000以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 같이 나와도 발동한다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x~=e:GetHandler() and x:GetControler()==tp and x:IsClass(0,RACE_CHIJU) and x:IsSigni()
  end)
  e1:SetOperation(function(e,tp,eg)
    local x,h=eg:GetFirst(),e:GetHandler()
    -- [まで] ターン終了時まで
    if x:IsLocation(LOCATION_SZONE) then aux.AddPower(e,x,4000) end
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,4000) end
  end)
  c:RegisterEffect(e1)
  -- 파워 20000 이상은 발동할 때만 본다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    for tc in Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()>=20000 end,tp,LOCATION_SZONE,0,nil):Iter() do
      -- [まで] ターン終了時まで 얻는 【自】
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2,tp2)
        local f=e2:GetHandler():GetFrontCard()
        if not (f and f:IsSigni() and f:GetPower()<=12000) then return end
        local x=Duel.SelectTarget(tp2,function(y) return y==f end,tp2,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if not x or not Duel.CanPayEna(tp2,"{R}{C}") or not Duel.SelectYesNo(tp2) then return end
        if Duel.PayEna(tp2,"{R}{C}") and x:IsRelateToEffect(e2) then Duel.Banish(x) end
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e2)
end
