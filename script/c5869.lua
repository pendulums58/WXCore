-- WXDi-P15-004 オールアウトバトル
-- ターン終了時まで、あなたのすべてのルリグは以下の能力を得る。
-- 『【起】《ターン１回》《ダウン》：このルリグと共通する色を持つ対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ターン１回》《ダウン》：カードを１枚引くか【エナチャージ１】をする。』
local s,id=GetID()
function s.initial_effect(c)
  -- 그때 장에 있는 루리그만. 그 뒤 그로우하면 새 루리그는 얻지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      -- [まで] ターン終了時まで
      local g1=Effect.CreateEffect(e:GetHandler())
      g1:SetType(EFFECT_TYPE_IGNITION)
      g1:SetDescription(aux.Stringid(id,0))
      g1:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
      g1:SetCountLimit(1)
      g1:SetCost(aux.SelfDownCost)
      g1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        local col=e2:GetHandler():GetColor()
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp2,0,LOCATION_SZONE,1,1,nil)
      end)
      g1:SetOperation(aux.BanishOp)
      g1:SetReset(RESET_PHASE+PHASE_END)
      l:GrantEffect(g1)
      local g2=Effect.CreateEffect(e:GetHandler())
      g2:SetType(EFFECT_TYPE_IGNITION)
      g2:SetDescription(aux.Stringid(id,1))
      g2:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
      g2:SetCountLimit(1)
      g2:SetCost(aux.SelfDownCost)
      g2:SetOperation(function(e2,tp2)
        if Duel.SelectOption(tp2,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp2,1) else Duel.EnaCharge(tp2,1) end
      end)
      g2:SetReset(RESET_PHASE+PHASE_END)
      l:GrantEffect(g2)
    end
  end)
  c:RegisterEffect(e1)
end
