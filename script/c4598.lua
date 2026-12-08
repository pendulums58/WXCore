-- WXDi-CP02-051 歌住サクラコ
-- 【常】：対戦相手のターンの間、あなたの他の＜ブルアカ＞のシグニのパワーを＋2000する。
-- 【自】：このシグニがアタックしたとき、あなたのエナゾーンから＜ブルアカ＞のカード３枚をトラッシュに置いてもよい。そうした場合、このシグニをアップし、ターン終了時まで、このシグニは能力を失う。
-- 【絆自】：あなたのアタックフェイズ開始時、次の対戦相手のターン終了時まで、このシグニのパワーを＋5000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil):GetCount()>=3 end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if g:GetCount()<3 then return end
    Duel.SendToTrash(Duel.SelectCards(tp,g,3,3),REASON_EFFECT)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      Duel.Up(h)
      -- [まで] ターン終了時まで
      local l=Effect.CreateEffect(h)
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LOSE_ABILITY)
      l:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp end))
  e3:SetOperation(function(e)
    aux.AddPower(e,e:GetHandler(),5000,RESET_PHASE+PHASE_END,2) -- [まで]
  end)
  c:RegisterEffect(e3)
end
