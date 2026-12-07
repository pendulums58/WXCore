-- WX25-CP1-087 朱城ルミ
-- 【自】：あなたのターン終了時、あなたの他の＜ブルアカ＞のシグニを２体まで対象とし、それらのシグニ１体につきあなたのデッキの上からカードを１枚トラッシュに置いてもよい。そうした場合、次の対戦相手のターン終了時まで、それらのパワーを＋3000する。
-- 【絆常】：このシグニのパワーは＋4000される。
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
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,0,2,e:GetHandler())
  end)
  -- 덱이 대상 수보다 적으면 트래시에 둘 수 없고 아무 일도 없다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local n=g:GetCount()
    local top=Duel.GetDecktopGroup(tp,n)
    if n==0 or top:GetCount()<n or not Duel.SelectYesNo(tp) or Duel.SendToTrash(top,REASON_EFFECT)<n then return end
    -- [まで] 次の対戦相手のターン終了時まで
    for x in g:Iter() do
      if x:IsRelateToEffect(e) then
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_UPDATE_POWER)
        e1:SetValue(3000)
        e1:SetReset(RESET_PHASE+PHASE_END,2)
        x:RegisterEffect(e1)
      end
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(4000)
  c:RegisterEffect(eb)
end
