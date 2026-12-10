-- PR-Di013 飛躍する蓄積
-- このスペルを使用する際、使用コストとして追加でエクシード４を支払ってもよい。
-- 以下の３つから１つを選ぶ。ターン終了時まで、あなたのセンタールリグは選んだ能力を得る。追加でエクシード４を支払っていた場合、代わりに２つ選ぶ。
-- ①「【自】《ターン１回》：このルリグがアタックしたとき、カードを１枚引く。」
-- ②「【自】《ターン１回》：このルリグがアタックしたとき、【エナチャージ１】をする。」
-- ③「【自】《ターン１回》：このルリグがアタックしたとき、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。」
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(4))
  e1:SetOperation(function(e,tp)
    local n=e:GetLabel()==1 and 2 or 1
    local center=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) end,tp,LOCATION_LRIG,0,nil):GetFirst()
    local modes=Duel.SelectModes(tp,n,n,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    if not center then return end
    for _,i in ipairs(modes) do
      -- [まで] ターン終了時まで
      local t=Effect.CreateEffect(e:GetHandler())
      t:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      t:SetDescription(aux.Stringid(id,i))
      t:SetCode(EVENT_ATTACK)
      t:SetCountLimit(1)
      if i==0 then t:SetOperation(function(e2,tp2) Duel.Draw(tp2,1) end)
      elseif i==1 then t:SetOperation(function(e2,tp2) Duel.EnaCharge(tp2,1) end)
      else
        t:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
          if chk==0 then return true end
          Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
        end)
        t:SetOperation(function(e2)
          local tc=Duel.GetFirstTarget()
          if tc and tc:IsRelateToEffect(e2) then Duel.SendToTrash(tc,REASON_EFFECT) end
        end)
      end
      t:SetReset(RESET_PHASE+PHASE_END)
      center:GrantEffect(t)
    end
  end)
  c:RegisterEffect(e1)
end
