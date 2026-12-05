-- WXDi-P11-007 アイヤイ★ショーダウン
-- 【自】《ターン１回》：あなたのターンの間、あなたのエナゾーンからシグニ１枚が手札に加わるか場に出たとき、【エナチャージ１】をする。
-- 【出】：あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
-- 【起】《ゲーム１回》《緑×0》：あなたのシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、あなたのエナゾーンからレベル２以下のシグニを１枚まで対象とし、それとこのシグニの場所を入れ替える。それの【出】能力は発動しない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 패에 넣기·장에 내기 두 사건이 《ターン１回》를 같이 쓴다
  for _,code in ipairs{EVENT_TO_HAND,EVENT_ON_PLAY} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_LRIG)
    e1:SetCondition(function(e,tp,eg)
      if Duel.GetTurnPlayer()~=tp or s.used(e)==Duel.GetTurnCount() then return false end
      return eg:Filter(function(x) return x:IsSigni() and x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_ENA) end,nil):GetCount()>0
    end)
    e1:SetOperation(function(e,tp)
      if s.used(e)==Duel.GetTurnCount() then return end
      s.turn[e:GetHandler():GetFieldID()]=Duel.GetTurnCount()
      Duel.EnaCharge(tp,1)
    end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,2))
    g:SetCode(EVENT_BANISHED)
    g:SetRange(LOCATION_SZONE)
    g:SetCondition(function(e2,p,eg,ep,ev,re,r) return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e2:GetHandler() end)
    g:SetTarget(function(e2,p,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(p,function(x) return x:IsSigni() and x:IsLevelBetween(1,2) end,p,LOCATION_ENA,0,0,1,nil)
    end)
    -- 바꿔서 나온 시그니는 업 상태(FAQ 1)
    g:SetOperation(function(e2,p)
      local x,h=Duel.GetFirstTarget(),e2:GetHandler()
      if not (x and x:IsRelateToEffect(e2)) or not h:IsLocation(LOCATION_SIGNI) then return end
      local zone
      for _,n in ipairs{"signi_left","signi_center","signi_right"} do if h:IsInZone(n) then zone=n end end
      if Duel.SendToEna(h)==0 then return end
      Duel.PutOnField(x,p,true,false,false,zone)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
s.turn={}
function s.used(e) return s.turn[e:GetHandler():GetFieldID()] end
