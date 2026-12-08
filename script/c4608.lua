-- WXDi-CP02-063 下江コハル
-- 【自】：あなたのターン終了時、あなたのデッキの一番上を公開する。その後、そのカードが＜ブルアカ＞の場合、あなたの＜ブルアカ＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋4000する。
-- 【絆常】：対戦相手のターンの間、このシグニは【シャドウ（レベル２以下）】を得る。（このシグニは対戦相手のレベル２以下のルリグとレベル２以下のシグニによって対象にされない）
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not top then return end
    Duel.RevealCards(top)
    if ba(top) then
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,nil)
      if g:GetCount()>0 then
        local tc=Duel.SelectCards(tp,g,1,1):GetFirst()
        if tc then aux.AddPower(e,tc,4000,RESET_PHASE+PHASE_END,2) end -- [まで]
      end
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】 【シャドウ（レベル２以下）】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  e2:SetValue(function(e,from) return (from:IsSigni() or from:IsType(TYPE_LRIG)) and from:GetLevel()<=2 end)
  c:RegisterEffect(e2)
end
