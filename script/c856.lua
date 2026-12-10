-- SPDi37-13 アーク・ライト・オーラ
-- あなたのルリグ１体を対象とし、ターン終了時まで、それは「【自】：このルリグがアタックしたとき、このルリグをアップし、ターン終了時まで、このルリグは能力を失う。」を得る。
-- このターン、対戦相手は追加で《無》を支払わないかぎり【ガード】ができない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで 얻은 【自】
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Ability(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2)
        local x=e2:GetHandler()
        if not x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
        Duel.Up(x)
        -- [まで] ターン終了時まで
        local l=Effect.CreateEffect(x)
        l:SetType(EFFECT_TYPE_SINGLE)
        l:SetCode(EFFECT_LOSE_ABILITY)
        l:SetReset(RESET_PHASE+PHASE_END)
        x:RegisterEffect(l)
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(g)
    end
    -- [の間] 「このターン」 플레이어에. 어택마다 낸다, 루리그가 능력을 잃어도 남는다(FAQ 1)
    local gc=Effect.CreateEffect(h)
    gc:SetType(EFFECT_TYPE_FIELD)
    gc:SetCode(EFFECT_GUARD_COST)
    gc:SetLabel(GUARD_COST_ENA)
    gc:SetTargetRange(0,1)
    gc:SetValue(1)
    gc:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(gc,tp)
  end)
  c:RegisterEffect(e1)
end
