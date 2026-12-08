-- WXDi-CP02-064 守月スズミ
-- 【出】《白》：あなたの場に他の＜ブルアカ＞のシグニがある場合、ターン終了時まで、対戦相手のすべてのシグニは能力を失う。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：どちらか１つを選ぶ。①ターン終了時まで、対戦相手のすべてのシグニは能力を失う。②カードを２枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{W}")
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 then return end
    -- [まで] ターン終了時まで(FAQ 3: 発動時に場にいるシグニのみ)
    for tc in Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil):Iter() do
      local l=Effect.CreateEffect(e:GetHandler())
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LOSE_ABILITY)
      l:SetReset(RESET_PHASE+PHASE_END)
      tc:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(4000)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if op==0 then
      -- [まで] ターン終了時まで
      for tc in Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil):Iter() do
        local l=Effect.CreateEffect(e:GetHandler())
        l:SetType(EFFECT_TYPE_SINGLE)
        l:SetCode(EFFECT_LOSE_ABILITY)
        l:SetReset(RESET_PHASE+PHASE_END)
        tc:RegisterEffect(l)
      end
    else
      Duel.Draw(tp,2)
    end
  end)
  c:RegisterEffect(lb)
end
