-- WX24-P3-005 ブルー・オーバードライブ
-- あなたのレベル２以上のセンタールリグ１体を対象とし、次のあなたのエナフェイズ終了時まで、それのリミットを＋１し、それは以下の能力を得る。
-- 『【常】：あなたがダメージを受ける場合、代わりに手札を１枚捨ててもよい。そうした場合、このルリグはこの能力を失う。
-- 【起】《ターン１回》《ダウン》：カードを４枚引き、手札を２枚捨てる。』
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
    -- [の間] 얻은 【常】: 대신 패를 버리면 이 능력을 잃는다(코어의 SetCost 데미지 대체). 아메바 같은 「効果によって捨てられた」는 효과 데미지일 때만(FAQ 2)
    local lost=false
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    g1:SetRange(LOCATION_LRIG)
    g1:SetTargetRange(1,0)
    g1:SetCondition(function() return not lost end)
    g1:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil):GetCount()>0 end
      Duel.SendToTrash(Duel.SelectDiscard(tp2,1,1),REASON_COST+REASON_DISCARD)
      lost=true
    end)
    g1:SetReset(table.unpack(RESET))
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(h)
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Stringid(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetCountLimit(1)
    g2:SetCost(aux.SelfDownCost)
    g2:SetOperation(function(e2,tp2)
      Duel.Draw(tp2,4)
      aux.Discard(tp2,2)
    end)
    g2:SetReset(table.unpack(RESET))
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
end
