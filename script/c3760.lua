-- WX25-CP1-051 円堂シミコ
-- 【自】：あなたのターン終了時、あなたの他の＜ブルアカ＞のシグニのうち最もパワーの低いシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは【シャドウ（レベル２以下）】を得る。
-- （【シャドウ（レベル２以下）】を持つシグニは対戦相手のレベル２以下のルリグとレベル２以下のシグニによって対象にされない）
-- 【絆常】《相手ターン》：【シャドウ（レベル２以下）】
-- （《相手ターン》の能力は、対戦相手のターンの間にのみ有効になる）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler())
    local low
    for x in g:Iter() do if not low or x:GetPower()<low then low=x:GetPower() end end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) and x:GetPower()==low end,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetValue(function(e2,x) return x~=nil and x:GetLevel()<=2 end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】《相手ターン》: 레벨 2 이하의 루리그·시그니, 레벨 2 이하 시그니 카드의 라이프 버스트(WX25-CP1-050 FAQ 2)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_SHADOW)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  eb:SetValue(function(e,x) return x~=nil and x:GetLevel()<=2 end)
  c:RegisterEffect(eb)
end
