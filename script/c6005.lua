-- WXDi-P16-063 爆砲　アルト//ディソナ
-- 【自】：このシグニがアタックしたとき、そのアタックがこのターン一度目の場合、次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。そのアタックがこのターン二度目の場合、ターン終了時まで、このシグニは「【常】：対戦相手のシグニがこのシグニとのバトルによってバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。」を得る。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 무효가 된 어택도 한 번으로 센다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local n=Duel.GetAttackCount()
    if n==1 then
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(4000)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
    elseif n==2 then
      -- [まで] ターン終了時まで 「【常】：対戦相手のシグニがこのシグニとのバトルによってバニッシュされる場合、…トラッシュに置かれる。」
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_FIELD)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EFFECT_MOVE_REDIRECT)
      g:SetRange(LOCATION_SZONE)
      g:SetTargetRange(0,LOCATION_SZONE)
      g:SetTarget(function(e2,x) return x:IsSigni() end)
      g:SetValue(function(e2,x,from,to,r)
        if r&REASON_BATTLE~=0 then return aux.REDIRECT.KILL_TO_TRASH(e2,x,from,to,r) end
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      h:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで 「【常】：アタックできない。」
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetDescription(aux.Stringid(id,1))
      e1:SetCode(EFFECT_CANNOT_ATTACK)
      e1:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(e1)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
