-- WX26-P1-099 コードイート　チョコバナナマフィン
-- 【出】エナゾーンから＜調理＞のシグニ１枚をトラッシュに置く：ターン終了時まで、このシグニは【ランサー（パワー3000以下のシグニ）】を得る。
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_CHOURI) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return eg:GetCount()>0 end
    local sg=Duel.SelectCards(tp,eg,1,1)
    return sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_COST)
  end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【ランサー（パワー3000以下のシグニ）】を得る
      local l=Effect.CreateEffect(h)
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LANCER)
      l:SetValue(function(e2,x) return x:GetPower()<=3000 end)
      l:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] 次にシグニによってダメージを受ける場合、代わりにダメージを受けない
    local nd=Effect.CreateEffect(e:GetHandler())
    nd:SetType(EFFECT_TYPE_FIELD)
    nd:SetCode(EFFECT_NO_DAMAGE)
    nd:SetProperty(EFFECT_FLAG_NEXT_USE)
    nd:SetTargetRange(1,0)
    nd:SetTarget(function(e2,src) return src and src:IsSigni() end)
    nd:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(nd,tp)
  end)
  c:RegisterEffect(lb)
end
