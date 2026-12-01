-- WXDi-P03-034 ムジカ／／パワーボム
-- 【出】：あなたのトラッシュからシグニを２枚まで対象とし、それらを能力を持たないシグニとして場に出す。ターン終了時、それらを場からトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  -- 【ハーモニー】는 발동하지 않는다(FAQ 1, aux.AddHarmony). 【ライズ】는 나오기 전까지 능력이 있다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local out=Group.CreateGroup()
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) and Duel.PutOnField(x,tp) then
        out:AddCard(x)
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_LOSE_ABILITY)
        x:RegisterEffect(e1)
      end
    end
    if out:GetCount()==0 then return end
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e2:SetCode(EVENT_TURN_END)
    e2:SetOperation(function()
      local g=out:Filter(function(x) return x:IsLocation(LOCATION_SZONE) end,nil)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end)
    e2:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
