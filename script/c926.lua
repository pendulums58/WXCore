-- SPDi43-03 エクス・スリーNEO
-- 【起】《赤×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする。
-- 【起】《ゲーム１回》バーテックス　ルリグデッキからアーツ１枚をルリグトラッシュに置く：対戦相手のライフクロス１枚をクラッシュする。ターン終了時まで、このルリグは「【自】：このルリグがアタックしたとき、そのアタック終了時、そのアタックによって対戦相手にダメージが与えられていなかった場合、《赤》を支払ってもよい。そうした場合、このルリグをアップする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  c:RegisterEffect(s.SoulFromUnder(c,aux.Ability(id,0)))
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(s.ArtsCost)
  e2:SetOperation(function(e,tp)
    Duel.Crush(1-tp,1)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 얻은 【自】. 어택할 때마다(FAQ 2)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,1))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local lrig=e2:GetHandler()
      local done=false
      local d=Effect.CreateEffect(lrig)
      d:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      d:SetDescription(aux.Ability(id,1))
      d:SetCode(EVENT_ATTACK_END)
      d:SetCondition(function() return not done end)
      d:SetOperation(function(e3,tp3)
        done=true
        if Duel.IsAttackDamaged() then return end
        if Duel.CanPayEna(tp3,"{R}") and Duel.SelectYesNo(tp3) and Duel.PayEna(tp3,"{R}") and lrig:IsLocation(LOCATION_LRIG) then Duel.Up(lrig) end
      end)
      d:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(d,tp2)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
function s.IsLrigCard(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
-- 「【起】《×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする」. 1체에 2장 이상은 붙일 수 없다(FAQ 1)
function s.SoulFromUnder(c,desc)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(desc)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e) return e:GetHandler():GetUnderGroup():Filter(s.IsLrigCard,nil):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.IsExistingTarget(function(x) return x:IsSigni() and not x:GetSoul() end,tp,LOCATION_SZONE,0,1,nil) end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:GetSoul() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local u=e:GetHandler():GetUnderGroup():Filter(s.IsLrigCard,nil)
    if tc and tc:IsRelateToEffect(e) and u:GetCount()>0 then Duel.Soul(Duel.SelectCards(tp,u,1,1):GetFirst(),tc) end
  end)
  return e1
end
-- 「ルリグデッキからアーツ１枚をルリグトラッシュに置く」
function s.ArtsCost(e,tp,eg,ep,ev,re,r,rp,chk)
  local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LDECK,0,nil)
  if chk==0 then return g:GetCount()>0 end
  Duel.SendToLrigTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
end
