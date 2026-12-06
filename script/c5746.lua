-- WXDi-P13-056 コードアート　LION//ディソナ
-- 【常】：あなたのターンの間、あなたのトラッシュにスペルが３枚以上あるかぎり、このシグニのパワーは＋5000される。
-- 【自】：あなたがスペルを使用したとき、ターン終了時まで、このシグニは「【常】：対戦相手のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local tp=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) end,tp,LOCATION_TRASH,0,nil):GetCount()>=3
  end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_USE_CARD)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep) return ep==tp and eg:GetFirst():IsType(TYPE_SPELL) end)
  -- 놓이는 곳만 바뀐다: 「バニッシュされたとき」는 발동한다(FAQ 1)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [の間] ターン終了時まで 이 시그니가 얻는 【常】: 상대 시그니가 이 시그니와의 배틀로 바니시되면 트래시로
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetRange(LOCATION_SZONE)
    e1:SetTargetRange(0,LOCATION_SZONE)
    e1:SetTarget(function(e3,x) return x:IsSigni() end)
    e1:SetValue(function(e3,x,from,to,r)
      if r&REASON_BATTLE~=0 then return aux.REDIRECT.KILL_TO_TRASH(e3,x,from,to,r) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
