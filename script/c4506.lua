-- WXDi-CP01-027 コード２４３４　フレン・E・ルスタリオ
-- 【常】：あなたの《フレン・スラッシュ》の使用コストは《無×3》減る。
-- 【自】《ターン１回》：あなたの場に＜バーチャル＞のシグニが３体ある間、対戦相手のシグニ１体があなたの効果によって手札に戻ったとき、カードを１枚引くか【エナチャージ１】をする。
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー10000以下のシグニ１体を対象とし、手札から《ガードアイコン》を持つシグニを１枚捨ててもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

local SLASH=4543  -- 《フレン・スラッシュ》
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_REDUCE_COST)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:IsCardName(SLASH) end)
  e1:SetEnaCost("{C}")
  e1:SetValue(3)
  c:RegisterEffect(e1)
  -- 3체가 아닐 때는 발동하지 않으니 횟수도 쓰지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_HAND)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetMatchingGroup(virtual,tp,LOCATION_SIGNI,0,nil):GetCount()<3 then return false end
    if rp~=tp or r&REASON_EFFECT==0 then return false end
    for x in eg:Iter() do if x:GetOwner()~=tp and x:IsPreviousLocation(LOCATION_SIGNI) then return true end end
    return false
  end)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT+REASON_DISCARD)>0 and tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
