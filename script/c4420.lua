-- WX26-P2-049 ??????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    -- [??] ???????????????????????1?????????????1?????????????????
    local ag=Effect.CreateEffect(e:GetHandler())
    ag:SetType(EFFECT_TYPE_FIELD)
    ag:SetDescription(aux.Ability(id,0))
    ag:SetCode(EFFECT_ASSIST_GROW_UNDER)
    ag:SetTargetRange(1,0)
    Duel.RegisterEffect(ag,tp)
    -- ??????????????????????????????????????????????1??????
    local ig=Effect.CreateEffect(e:GetHandler())
    ig:SetType(EFFECT_TYPE_IGNITION)
    ig:SetDescription(aux.Ability(id,1))
    ig:SetCountLimit(1)
    ig:SetEnaCost("{C}")
    ig:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local col=0
      for l in Duel.GetMatchingGroup(nil,tp2,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do col=col|l:GetColor() end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and (x:GetColor()&col)~=0 end,tp2,LOCATION_TRASH,0,1,1,nil)
    end)
    ig:SetOperation(function(e2,tp2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_TRASH) and (Duel.GetMatchingGroup(nil,tp2,LOCATION_SZONE,0,nil):GetCount()<3) then Duel.PutOnField(tc,tp2) end
    end)
    Duel.RegisterEffect(ig,tp)
  end)
  c:RegisterEffect(e1)
end
