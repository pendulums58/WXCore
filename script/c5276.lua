-- WXDi-P06-023 ゆかゆか☆どじゃーん
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- 【出】：このターン終了時、対戦相手が《無》を支払うか手札を１枚捨てないかぎり、このカードをルリグデッキに戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  -- 나온 턴의 종료 시에만. 아래 루리그의 【出】은 발동하지 않는다(FAQ 1·2). 리미트가 줄면 룰 처리(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local fid=h:GetFieldID()
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function()
      if not h:IsLocation(LOCATION_ASSIST) or h:GetFieldID()~=fid then return end
      local p=1-tp
      local hand=Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>0
      local pay=Duel.CanPayEna(p,"{C}")
      if (hand or pay) and Duel.SelectYesNo(p) then
        local m=hand and pay and Duel.SelectOption(p,aux.Stringid(id,0),aux.Stringid(id,1)) or (pay and 0 or 1)
        if m==0 and Duel.PayEna(p,"{C}") then return end
        if m==1 and aux.Discard(p,1)>0 then return end
      end
      Duel.ReturnLrig(h)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
