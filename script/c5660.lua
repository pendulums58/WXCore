-- WXDi-P12-041 アイヤイ　ニンニン
-- 【出】：ターン終了時まで、このルリグは「【自】《ターン１回》：あなたのシグニ１体がバトルによってシグニ１体をバニッシュしたとき、あなたのエナゾーンからシグニを１枚まで対象とし、それとそのあなたのシグニの場所を入れ替える。それの【出】能力は発動しない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 이 루리그가 얻는 【自】. 나온 시그니는 업 상태(FAQ 1)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_BANISHED)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp,eg,ep,ev,re,r)
      local b=Duel.GetBanisher()
      return r&REASON_BATTLE~=0 and b~=nil and b:GetControler()==tp
    end)
    g:SetTarget(function(e2,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      s.banisher=Duel.GetBanisher()
      Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil)
    end)
    g:SetOperation(function(e2,tp)
      local x,b=Duel.GetFirstTarget(),s.banisher
      if not (x and x:IsRelateToEffect(e2)) or not (b and b:IsLocation(LOCATION_SIGNI)) then return end
      local zone
      for _,n in ipairs{"signi_left","signi_center","signi_right"} do if b:IsInZone(n) then zone=n end end
      if Duel.SendToEna(b)==0 then return end
      Duel.PutOnField(x,tp,true,false,false,zone)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
