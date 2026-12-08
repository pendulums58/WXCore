-- WX26-P1-064 羅闘菌姫　インフル
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《ナナシ　其ノ参ノ天》がいる場合、以下の２つから２つまで選ぶ。
-- ①ターン終了時まで、対戦相手の感染状態のすべてのシグニは能力を失う。
-- ②あなたのエナゾーンから＜微菌＞のシグニ２枚をトラッシュに置く。そうした場合、ターン終了時まで、対戦相手のすべてのシグニのパワーを－5000する。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:GetCode()==4297 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ms=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1))
    local mask=0
    for _,m in ipairs(ms) do mask=mask|(1<<m) end
    e:SetLabel(mask)
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 then
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsInfected() end,tp,0,LOCATION_SZONE,nil)
      for tc in g:Iter() do aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
    end
    if (mask&2)~=0 then
      local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_BIKIN) end,tp,LOCATION_ENA,0,nil)
      if eg:GetCount()>=2 then
        local sg=Duel.SelectCards(tp,eg,2,2)
        if sg:GetCount()==2 and Duel.SendToTrash(sg,REASON_EFFECT) then
          local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil)
          for tc in og:Iter() do aux.AddPower(e,tc,-5000) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-5000) end
  end)
  c:RegisterEffect(e2)
end
