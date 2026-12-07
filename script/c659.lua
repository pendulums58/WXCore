-- WX25-P1-112 幻怪　フタクチ
-- 【起】アップ状態のルリグ１体をダウンする：ターン終了時まで、この方法でダウンしたルリグと同じレベルの対戦相手のすべてのシグニは能力を失う。
-- ライフバースト：どちらか１つを選ぶ。①ターン終了時まで、対戦相手のすべてのシグニは能力を失う。②カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>0 end
    local l=Duel.SelectCards(tp,g,1,1):GetFirst()
    Duel.Down(l,REASON_COST)
    e:SetLabel(l:GetLevel())
  end)
  e1:SetOperation(function(e,tp)
    local lv=e:GetLabel()
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetLevel()==lv end,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,2) return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e2)
end
