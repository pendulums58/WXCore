-- WX25-CP1-039 秤アツコ
-- 【常】：あなたのアップ状態の＜ブルアカ＞のシグニ１体が対戦相手の効果によって場を離れる場合、代わりに《白》を支払ってもよい。そうした場合、そのシグニをダウンする。
-- 【自】：あなたのターン終了時、あなたのすべての＜ブルアカ＞のシグニをアップする。
-- 【絆常】《相手ターン》：あなたのシグニのパワーを＋3000する。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 대신하는 행동: 《白》을 내고 다운
aux.LEAVE_GUARD_OPS[id]=function(ge,x)
  local p=x:GetControler()
  if Duel.PayEna(p,"{W}") then Duel.Down(x) end
end
function s.initial_effect(c)
  -- [の間] 【常】 상대 효과의 이동만. 파워 0 이하의 룰 바니시는 아니다(FAQ 1). 고른 것이 내 쪽이어도 상대 효과면 된다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and ba(x) and x:IsUp() end)
  e1:SetCondition(function(e) return Duel.CanPayEna(e:GetHandlerPlayer(),"{W}") end)
  c:RegisterEffect(e1)
  -- 《音瀬コタマ》보다 먼저 처리할 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_SZONE,0,nil):Iter() do Duel.Up(x) end
  end)
  c:RegisterEffect(e2)
  -- [の間] 【絆常】《相手ターン》
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_UPDATE_POWER)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetTargetRange(LOCATION_SZONE,0)
  e3:SetTarget(function(e,x) return x:IsSigni() end)
  e3:SetCondition(aux.BondCon(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end))
  e3:SetValue(3000)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e4)
end
