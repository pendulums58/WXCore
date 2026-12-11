-- WXDi-CP01-025 コード２４３４　椎名唯華
-- 【常】：このシグニがダウン状態であるかぎり、あなたの＜バーチャル＞のシグニのパワーを＋3000する。
-- 【出】：あなたのデッキの一番上を見る。そのカードをデッキの一番下に置いてもよい。
-- 【起】《ダウン》：あなたのデッキの一番上を公開する。そのカードが＜バーチャル＞のシグニの場合、カードを１枚引く。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- [の間] 【常】 자신도 ＜バーチャル＞이라 ＋3000(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return virtual(x) end)
  e1:SetCondition(function(e) return not e:GetHandler():IsUp() end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    if Duel.SelectYesNo(tp) then Duel.SendToDeckBottom(g,false) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCost(aux.SelfDownCost)
  e3:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and virtual(x) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e3)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
