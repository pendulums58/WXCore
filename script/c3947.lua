-- WX25-P1-090 コードライド　イネカリキ
-- 【常】：このシグニのパワーはこのシグニの下にあるシグニ１枚につき＋2000される。
-- 【出】手札から共通するクラスを持たない緑のシグニ２枚をこのシグニの下に置く：【エナチャージ２】
-- （シグニの下に置かれるカードは表向きである）
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetValue(function(e) return 2000*e:GetHandler():GetUnderGroup():Filter(function(x) return x:IsType(TYPE_SIGNI) end,nil):GetCount() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_HAND,0,nil)
    if chk==0 then
      for a in g:Iter() do for b in g:Iter() do if a~=b and aux.NoCommonClass(Group.CreateGroup(a,b)) then return true end end end
      return false
    end
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==2 and aux.NoCommonClass(sg) end)
    Duel.PutUnder(e:GetHandler(),Duel.SelectCards(tp,g,2,2))
  end)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,2)
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] 「このターン、次に」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(lb)
end
