-- WX24-P3-085 中罠　アシククリ
-- 【自】：このシグニがアタックしたとき、このシグニと同じシグニゾーンにある【マジックボックス】１つを表向きにしトラッシュに置いてもよい。そのカードが【ライフバースト】を持つ場合、ターン終了時まで、このシグニは【ランサー（パワー5000以下のシグニ）】を得る。【ライフバースト】を持たない場合、このアタックを無効にし、【エナチャージ３】をする。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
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
      if not h:IsLocation(LOCATION_SIGNI) then return end
      -- [まで] ターン終了時まで 【ランサー（パワー5000以下のシグニ）】
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LANCER)
      e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetPower()<=5000 end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      h:GrantEffect(e1)
      return
    end
    Duel.NegateAttack()
    Duel.EnaCharge(tp,3)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
