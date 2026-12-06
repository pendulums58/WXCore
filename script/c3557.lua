-- WX24-P3-069 中罠　ヒノワクグリ
-- 【自】：このシグニがアタックしたとき、このシグニと同じシグニゾーンにある【マジックボックス】１つを表向きにしトラッシュに置いてもよい。その後、そのカードが【ライフバースト】を持つ場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。【ライフバースト】を持たない場合、このアタックを無効にし、あなたのルリグ１体を対象とし、ターン終了時まで、それは「【常】：対戦相手は追加で《無》《無》《無》を支払わないかぎり【ガード】ができない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local b=h:IsLocation(LOCATION_SIGNI) and Duel.GetMagicBox(h:GetZone()) or nil
    if not b or not Duel.SelectYesNo(tp) then return end
    local lb=b:IsLifeBurst()
    Duel.TrashMagicBox(b)
    if lb then
      local m=aux.BanishPowerLimit(e,8000)
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
      return
    end
    Duel.NegateAttack()
    local l=Duel.SelectTarget(tp,nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil):GetFirst()
    if not l then return end
    -- [まで] ターン終了時まで 얻은 【常】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_GUARD_COST)
    e1:SetLabel(GUARD_COST_ENA)
    e1:SetValue(3)
    e1:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    l:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
