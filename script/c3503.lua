-- WX24-P3-001 クリスタル・エクスプロージョン
-- あなたのレベル２以上のセンタールリグ１体を対象とし、次のあなたのエナフェイズ終了時まで、それのリミットを＋１し、それは以下の能力を得る。
-- 『【自】：あなたのアタックフェイズ開始時、このルリグをアップする。
-- 【起】《ターン１回》《ダウン》：あなたのデッキの上からカードを４枚見る。その中からカードを２枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。』
local s,id=GetID()
-- 「次のあなたのエナフェイズ終了時まで」: 메인 페이즈(내 턴)에 쓰므로 상대 엔나 페이즈 → 내 엔나 페이즈 = 2번. 그로우하면 새 루리그는 갖지 않는다(FAQ 1)
local RESET={RESET_PHASE+PHASE_ENA,2}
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
    local g1=Effect.CreateEffect(h)
    g1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g1:SetDescription(aux.Stringid(id,0))
    g1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    g1:SetRange(LOCATION_LRIG)
    g1:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 end)
    g1:SetOperation(function(e2) local x=e2:GetHandler() if x:IsLocation(LOCATION_LRIG) then Duel.Up(x) end end)
    g1:SetReset(table.unpack(RESET))
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(h)
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Stringid(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetCountLimit(1)
    g2:SetCost(aux.SelfDownCost)
    g2:SetOperation(function(e2,tp2)
      local g=Duel.GetDecktopGroup(tp2,4)
      if g:GetCount()==0 then return end
      Duel.ConfirmCards(tp2,g)
      local a=Duel.SelectCards(tp2,g,0,2)
      if a:GetCount()>0 then Duel.SendToHand(a) end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp2,rest),false) end
    end)
    g2:SetReset(table.unpack(RESET))
    tc:GrantEffect(g2)
  end)
  c:RegisterEffect(e1)
end
