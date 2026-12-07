-- WX25-CP1-062 豊見コトリ
-- 【自】：あなたのターン終了時、手札を１枚捨ててもよい。そうした場合、次の対戦相手のターン終了時まで、あなたのすべての＜ブルアカ＞のシグニのパワーを＋4000する。
-- 【絆自】：あなたのアタックフェイズ開始時、アップ状態のこのシグニをダウンしてもよい。そうした場合、カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp)
      or Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)==0 then return end
    -- [まで] 次の対戦相手のターン終了時まで
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_SZONE,0,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(4000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp end))
  eb:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and h:IsUp() and Duel.SelectYesNo(tp) then
      Duel.Down(h)
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(eb)
end
