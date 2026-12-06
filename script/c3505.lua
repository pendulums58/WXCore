-- WX24-P3-003 勇気爆熱
-- あなたのレベル２以上のセンタールリグ１体を対象とし、次のあなたのエナフェイズ終了時まで、それのリミットを＋１し、それは以下の能力を得る。
-- 『【常】：あなたの手札が３枚以下であるかぎり、あなたは対戦相手のルリグによってダメージを受けない。
-- 【起】《ターン１回》《ダウン》：カードを２枚引くか【エナチャージ２】をする。』
local s,id=GetID()
local RESET={RESET_PHASE+PHASE_ENA,2}  -- 상대 엔나 페이즈 → 내 엔나 페이즈
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:GetLevel()>=2 end,tp,LOCATION_LRIG,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次のあなたのエナフェイズ終了時まで
    local l=Effect.CreateEffect(h)
    l:SetType(EFFECT_TYPE_SINGLE)
    l:SetCode(EFFECT_UPDATE_LIMIT)
    l:SetValue(1)
    l:SetReset(table.unpack(RESET))
    tc:RegisterEffect(l)
    -- [の間] 얻은 【常】
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EFFECT_NO_DAMAGE)
    g1:SetRange(LOCATION_LRIG)
    g1:SetTargetRange(1,0)
    g1:SetValue(aux.DAMAGE.OPP_LRIG)
    g1:SetCondition(function(e2) return Duel.GetMatchingGroup(nil,e2:GetHandlerPlayer(),LOCATION_HAND,0,nil):GetCount()<=3 end)
    g1:SetReset(table.unpack(RESET))
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(h)
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Stringid(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetCountLimit(1)
    g2:SetCost(aux.SelfDownCost)
    g2:SetOperation(function(e2,tp2)
      if Duel.SelectOption(tp2,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.Draw(tp2,2) else Duel.EnaCharge(tp2,2) end
    end)
    g2:SetReset(table.unpack(RESET))
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
end
