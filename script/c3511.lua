-- WX24-P3-009 ダーク・ブルーム
-- あなたのレベル２以上のセンタールリグ１体を対象とし、次のあなたのエナフェイズ終了時まで、それのリミットを＋１し、それは以下の能力を得る。
-- 『【常】：あなたのライフクロスがリフレッシュによってトラッシュに移動する場合、代わりにこのルリグはこの能力を失う。
-- 【起】《ターン１回》《ダウン》：あなたのデッキの上からカードを５枚トラッシュに置く。その後、あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。』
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
    -- [の間] 얻은 【常】: 리프레시 때 라이프 클로스가 트래시로 가지 않고, 대신 이 능력을 잃는다. 라이프가 없으면 잃지 않는다(FAQ 1)
    local lost=false
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EFFECT_NO_REFRESH_LIFE)
    g1:SetRange(LOCATION_LRIG)
    g1:SetTargetRange(1,0)
    g1:SetCondition(function() return not lost end)
    g1:SetReset(table.unpack(RESET))
    tc:GrantEffect(g1)
    local w=Effect.CreateEffect(h)
    w:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    w:SetCode(EVENT_REFRESH)
    w:SetCondition(function(e2,tp2,eg,ep) return not lost and ep==tp2 and Duel.GetLifetopGroup(tp2,1):GetCount()>0 end)
    w:SetOperation(function() lost=true end)
    w:SetReset(table.unpack(RESET))
    Duel.RegisterEffect(w,tp)
    local g2=Effect.CreateEffect(h)
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Stringid(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetCountLimit(1)
    g2:SetCost(aux.SelfDownCost)
    g2:SetOperation(function(e2,tp2)
      Duel.SendToTrash(Duel.GetDecktopGroup(tp2,5),REASON_EFFECT)
      local x=Duel.SelectTarget(tp2,Card.IsSigni,tp2,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if x then Duel.SendToHand(x) end
    end)
    g2:SetReset(table.unpack(RESET))
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
end
