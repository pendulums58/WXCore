-- WX24-P4-048 翠美姫　ムンクシャウト
-- 【常】：あなたの他のシグニのパワーを＋2000する。
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュからシグニ１枚を対象とし、それをデッキの一番下に置いてもよい。その後、この方法でデッキに移動したシグニと同じパワーの対戦相手のシグニ１体を対象とし、《緑》《無》を支払ってもよい。そうした場合、それをエナゾーンに置く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 에나 존에 두는 것은 바니시가 아니다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
    if not x or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(x)
    if not x:IsLocation(LOCATION_MDECK) then return end
    local p=x:GetPower()
    local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetPower()==p end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc and Duel.CanPayEna(tp,"{G}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}{C}") then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.EnaCharge(tp,1) return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e3)
end
