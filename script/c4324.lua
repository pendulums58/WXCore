-- WX26-P1-061 コードハッピー　ウェディング
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《メル＝エンゼルキス》がいる場合、【エナチャージ１】をする。
-- 【自】：あなたのアタックフェイズ開始時、【アクセ】が付いているあなたのシグニを２体まで対象とし、次の対戦相手のターン終了時まで、それらのパワーを＋5000する。
-- 【起】《コインアイコン》《コインアイコン》：ターン終了時まで、このシグニは【ランサー（パワー5000以下のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:GetCode()==4295 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsAcce() end,tp,LOCATION_SZONE,0,0,2,nil)
  end)
  e2:SetOperation(function(e)
    local g=Duel.GetTargets()
    if g then
      for tc in g:Iter() do
        if tc:IsLocation(LOCATION_SZONE) then do local p=Effect.CreateEffect(e:GetHandler()) p:SetType(EFFECT_TYPE_SINGLE) p:SetCode(EFFECT_UPDATE_POWER) p:SetValue(5000) p:SetReset(RESET_PHASE+PHASE_END,2) tc:RegisterEffect(p) end end
      end
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCoinCost(2)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【ランサー（パワー5000以下のシグニ）】を得る
      local l=Effect.CreateEffect(h)
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LANCER)
      l:SetValue(function(e2,x) return x:GetPower()<=5000 end)
      l:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e3)
end
