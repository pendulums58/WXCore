-- WX24-P1-003 鏡花炎月
-- 以下の３つから２つまで選ぶ。
-- ①あなたのシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
-- ②手札をすべて捨て、カードを４枚引く。
-- ③手札を３枚捨ててもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。そのカードのライフバーストは発動しない。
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
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()&1~=0 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end
    end
    -- 0장이어도 4장 뽑는다(FAQ 1). ②로 뽑은 패로 ③을 할 수 있다(FAQ 2)
    if m&2~=0 then
      local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
      if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
      Duel.Draw(tp,4)
    end
    if m&4~=0 and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(tp) then
      Duel.SendToTrash(Duel.SelectDiscard(tp,3,3),REASON_EFFECT+REASON_DISCARD)
      Duel.Crush(1-tp,1,false,true)
    end
  end)
  c:RegisterEffect(e1)
end
