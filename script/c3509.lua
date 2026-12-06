-- WX24-P3-007 栄耀栄華
-- あなたのレベル２以上のセンタールリグ１体を対象とし、次のあなたのエナフェイズ終了時まで、それのリミットを＋１し、それは以下の能力を得る。
-- 『【自】：対戦相手の効果１つによってあなたのトラッシュにカードが合計１枚以上置かれたとき、その効果によってあなたのトラッシュに置かれたカードの中からカードを１枚まで対象とし、それを手札に加えるかエナゾーンに置く。
-- 【起】《ターン１回》《ダウン》：【エナチャージ２】をする。その後、あなたのエナゾーンからカードを１枚まで対象とし、それを手札に加える。』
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
    -- 효과 하나에 한 번(FAQ 3). 패를 버리게 해도(FAQ 1), 에나 지불은 아니다(FAQ 2). 리프레시로 없어졌으면 대상 없음(FAQ 4)
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EVENT_EFFECT_TO_TRASH)
    g1:SetRange(LOCATION_LRIG)
    g1:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp)
      return rp~=tp2 and eg:Filter(function(x) return x:GetOwner()==tp2 end,nil):GetCount()>0
    end)
    g1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTargetGroup(tp2,eg:Filter(function(x) return x:GetOwner()==tp2 and x:IsLocation(LOCATION_TRASH) end,nil),0,1)
    end)
    g1:SetOperation(function(e2,tp2)
      local x=Duel.GetFirstTarget()
      if not (x and x:IsRelateToEffect(e2)) then return end
      if Duel.SelectOption(tp2,x,aux.STR.TO_HAND,aux.STR.TO_ENA)==0 then Duel.SendToHand(x) else Duel.SendToEna(x) end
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
      Duel.EnaCharge(tp2,2)
      local x=Duel.SelectTarget(tp2,nil,tp2,LOCATION_ENA,0,0,1,nil):GetFirst()
      if x then Duel.SendToHand(x) end
    end)
    g2:SetReset(table.unpack(RESET))
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
end
