-- WX24-P2-051 羅輝石　ドラゴアゲート
-- 【自】《ターン１回》：コストか効果によってあなたが《ガードアイコン》を持たないカードを１枚捨てたとき、そのカードをトラッシュからエナゾーンに置く。
-- 【自】：あなたのアタックフェイズ開始時、《赤》《赤》《赤》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。（このシグニがアタックすると正面のシグニとバトルをせず対戦相手にダメージを与える）
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 같이 버리면 카드마다 트리거, 한 번만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_DISCARD~=0 and r&(REASON_EFFECT|REASON_COST)~=0 and r&REASON_GUARD==0
      and x and x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) and not x:HasGuardIcon()
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x and x:IsLocation(LOCATION_TRASH) then Duel.SendToEna(x) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.CanPayEna(tp,"{R}{R}{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{R}{R}") then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e3)
end
