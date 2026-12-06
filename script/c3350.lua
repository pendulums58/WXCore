-- WX24-P1-007 全力疾走
-- 以下の３つから２つまで選ぶ。
-- ①【エナチャージ３】
-- ②あなたのエナゾーンからシグニを３枚まで選び、それらを場に出す。次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋5000する。
-- ③次のあなたのアタックフェイズ開始時、あなたのシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetOperation(function(e,tp)
    local m,h=e:GetLabel(),e:GetHandler()
    if m&1~=0 then Duel.EnaCharge(tp,3) end
    if m&2~=0 then
      -- ①로 놓인 카드도 고를 수 있다(FAQ 1)
      local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil)
      for x in Duel.SelectCards(tp,g,0,3):Iter() do Duel.PutOnField(x,tp) end
      -- [まで] 처리할 때 장에 있는 시그니만(FAQ 2). 메인 페이즈(내 턴)라 다음 상대 턴 끝 = 엔드 2번
      for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
        local e1=Effect.CreateEffect(h)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_UPDATE_POWER)
        e1:SetValue(5000)
        e1:SetReset(RESET_PHASE+PHASE_END,2)
        x:RegisterEffect(e1)
      end
    end
    if m&4~=0 then
      -- 이 턴의 어택 페이즈 개시 시 한 번
      local done=false
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      e1:SetDescription(aux.Ability(id,0))
      e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
      e1:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 and not done end)
      e1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        done=true
        Duel.SelectTarget(tp2,Card.IsSigni,tp2,LOCATION_SIGNI,0,1,1,nil)
      end)
      e1:SetOperation(function(e2,tp2)
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsRelateToEffect(e2) then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end
      end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e1)
end
