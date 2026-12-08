-- WX26-P1-102 コードイート　モンブラン
-- 【常】《相手ターン》：下にカードが１枚以上あるこのシグニが場を離れる場合、代わりにこのシグニの下からすべてのカードをトラッシュに置いてもよい。
-- 【起】《ダウン》：このシグニの下からシグニ１枚を場に出す。
-- 【出】：あなたのエナゾーンから＜調理＞のシグニを１枚まで対象とし、それをこのシグニの下に置く。
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがルリグによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
local function trash_under(h)
  local ug=h:GetUnderGroup()
  if ug:GetCount()>0 then Duel.SendToTrash(ug,REASON_EFFECT) end
end
aux.LEAVE_GUARD_OPS[id]=function(ge) trash_under(ge:GetHandler()) end
function s.initial_effect(c)
  -- [の間] 相手ターン、下にカードがあるかぎり離脱置換
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetLabel(2)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return (Duel.GetTurnPlayer()~=e:GetHandlerPlayer()) and e:GetHandler():GetUnderGroup():GetCount()>0 end)
  e1:SetOperation(function(e) trash_under(e:GetHandler()) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local ug=h:GetUnderGroup():Filter(function(x) return x:IsSigni() end,nil)
    if ug:GetCount()>0 then
      local tc=Duel.SelectCards(tp,ug,1,1):GetFirst()
      if tc then Duel.PutOnField(tc,tp) end
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0, RACE_CHOURI) end,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    local tc=Duel.GetFirstTarget()
    if h:IsLocation(LOCATION_SZONE) and tc and tc:IsLocation(LOCATION_ENA) then Duel.PutUnder(h,tc) end
  end)
  c:RegisterEffect(e3)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] 次にルリグによってダメージを受ける場合、代わりにダメージを受けない
    local nd=Effect.CreateEffect(e:GetHandler())
    nd:SetType(EFFECT_TYPE_FIELD)
    nd:SetCode(EFFECT_NO_DAMAGE)
    nd:SetProperty(EFFECT_FLAG_NEXT_USE)
    nd:SetTargetRange(1,0)
    nd:SetTarget(function(e2,src) return src and src:IsType(TYPE_LRIG) end)
    nd:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(nd,tp)
  end)
  c:RegisterEffect(lb)
end
