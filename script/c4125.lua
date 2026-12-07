-- WX25-P3-056 紅天姫　Hハートアロー
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜天使＞のシグニがある場合、以下の２つから１つを選ぶ。①このシグニをアップする。②ターン終了時まで、このシグニのパワーを＋3000する。
-- 【起】《ターン１回》エナゾーンから＜天使＞のシグニ１枚をトラッシュに置く：あなたの場に《天弓へ一歩　ヒラナ》がいる場合、ターン終了時まで、このシグニは「【自】：このシグニがアタックしたとき、このシグニのパワー以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。」を得る。
local s,id=GetID()
local tenshi=aux.ClassFilter(0,RACE_TENSHI)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(tenshi,tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Up(h) else aux.AddPower(e,h,3000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCost(aux.EnaTrashCost(1,tenshi))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or Duel.GetMatchingGroup(function(x) return x:IsCardName(4096) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local m=e2:GetHandler():GetPower()
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=m end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(aux.BanishOp)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
