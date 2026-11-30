-- WXK11-075 轟書　ガブリエルト
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、あなたのルリグトラッシュにカードが４枚以上ある場合、ターン終了時まで、それのパワーを－7000する。８枚以上ある場合、代わりにターン終了時まで、それのパワーを－12000する。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_LTRASH,0,nil):GetCount()
    if n>=8 then aux.AddPower(e,tc,-12000) elseif n>=4 then aux.AddPower(e,tc,-7000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-3000) end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(e2)
end
