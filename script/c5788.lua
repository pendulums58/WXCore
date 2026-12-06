-- WXDi-P14-008 盛夏の成果　アン＝サード
-- 【自】：あなたのメインフェイズ開始時、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
-- 【起】《ターン１回》《緑×0》：あなたのシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【常】：対戦相手のターンの間、【シャドウ（レベル３以上）】を得る。」を得る。
-- 【起】エクシード４：フェゾーネマジックのクラフトから２種類を１枚ずつ公開しルリグデッキに加える。（フェゾーネマジックは５種類ある）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 다음 상대 턴 종료 시까지 「【常】：対戦相手のターンの間、【シャドウ（レベル３以上）】を得る。」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_SHADOW)
    g:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
    g:SetValue(function(e2,x) return x~=nil and x:GetLevel()>=3 end)
    g:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e2)

  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_IGNITION)
  e9:SetDescription(aux.Ability(id,2))
  e9:SetRange(LOCATION_LRIG)
  e9:SetExceedCost(4)
  -- 같은 종류 2장은 안 된다(FAQ 1). 공개하고 루리그 덱에
  e9:SetOperation(function(e,tp)
    local m=Duel.SelectModes(tp,2,2,aux.STR.FEZONE_WHITE,aux.STR.FEZONE_RED,aux.STR.FEZONE_BLUE,aux.STR.FEZONE_GREEN,aux.STR.FEZONE_BLACK)
    local g=Group.CreateGroup()
    for _,i in ipairs(m) do
      local x=Duel.AddCraft(({5859,5860,5861,5862,5863})[i+1],tp)
      if x then g:AddCard(x) end
    end
    if g:GetCount()>0 then Duel.ConfirmCards(1-tp,g) end
  end)
  c:RegisterEffect(e9)
end
