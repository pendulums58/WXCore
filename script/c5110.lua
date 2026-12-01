-- WXDi-P03-080 愛情
-- このスペルを使用する際、使用コストとして追加でエクシード４を支払ってもよい。（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）
-- あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋5000し、それは「【自】：このシグニがアタックしたとき、【エナチャージ１】をする。」を得る。追加でエクシード４を支払っていた場合、代わりにターン終了時まで、あなたのすべてのシグニのパワーを＋5000し、それらは「【自】：このシグニがアタックしたとき、【エナチャージ１】をする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(4))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()~=1 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil) end
  end)
  -- 2장 쓰면 【自】도 2개(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g
    if e:GetLabel()==1 then
      g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil)  -- [まで] 처리할 때 있는 시그니
    else
      g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    end
    for x in g:Iter() do
      aux.AddPower(e,x,5000)  -- [まで] ターン終了時まで
      local a=Effect.CreateEffect(e:GetHandler())
      a:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      a:SetDescription(aux.Stringid(id,0))
      a:SetCode(EVENT_ATTACK)
      a:SetOperation(function(e2,tp2) Duel.EnaCharge(tp2,1) end)
      a:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(a)
    end
  end)
  c:RegisterEffect(e1)
end
