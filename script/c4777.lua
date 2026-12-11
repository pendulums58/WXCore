-- WXDi-D06-016 ドライ＝リカブト
-- 【自】：このシグニがバニッシュされたとき、このシグニの正面にあったシグニ１体を対象とし、《無》《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－10000する。
-- 【出】《黒》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたの場にあるシグニが持つ色の種類１つにつき－3000する。（無色は色に含まれない）
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
function s.initial_effect(c)
  -- 바니시된 시점에 정면에 있던 시그니(배틀이면 그 상대, FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local fz=Duel.GetFrontZone(e:GetHandler():GetPreviousZone())
    if not fz then return end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetZone()==fz end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}{C}") then aux.AddPower(e,tc,-10000) end  -- [まで]
  end)
  c:RegisterEffect(e1)
  -- 서번트 ＃은 무색(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local m=0
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do m=m|x:GetColor() end
    local n=0
    for _,k in ipairs(COLORS) do if m&k~=0 then n=n+1 end end
    if n>0 then aux.AddPower(e,tc,-3000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
