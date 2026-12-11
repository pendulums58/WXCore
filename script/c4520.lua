-- WXDi-CP01-041 コード２４３４　フィナーナ 竜宮
-- 【常】：あなたの場に他の＜バーチャル＞のシグニがあるかぎり、対戦相手は追加で《無》を支払わないかぎり【ガード】ができない。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。②カードを１枚引く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
local function other_v(e) local h=e:GetHandler() return Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0 end

function s.initial_effect(c)
  -- [の間] 【常】 2체면 겹친다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GUARD_COST)
  e1:SetLabel(GUARD_COST_ENA)
  e1:SetValue(1)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(0,1)
  e1:SetCondition(other_v)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(lb)
end
