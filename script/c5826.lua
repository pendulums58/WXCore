-- WXDi-P14-053 フェスティバル・アウェイク
-- あなたの白のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋2000し、それは「【常】：対戦相手のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。」を得る。それが《幻怪姫　ドーナ//フェゾーネ》の場合、それは覚醒する。（シグニは覚醒すると場にあるかぎり覚醒状態になる）
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  -- 놓이는 곳만 바뀌고 「バニッシュされたとき」는 발동한다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local reset=Duel.GetTurnPlayer()==tp and 2 or 1
    -- [まで] 다음 상대 턴 종료 시까지
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(2000)
    e1:SetReset(RESET_PHASE+PHASE_END,reset)
    tc:GrantEffect(e1)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_MOVE_REDIRECT)
    g:SetRange(LOCATION_SZONE)
    g:SetTargetRange(0,LOCATION_SZONE)
    g:SetValue(function(e2,x,from,to,r)
      if r&REASON_BATTLE~=0 and aux.REDIRECT.KILL_TO_TRASH(e2,x,from,to,r) then return LOCATION_TRASH end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,reset)
    tc:GrantEffect(g)
    if tc:IsCardName(5814) then Duel.Awaken(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
