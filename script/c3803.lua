-- WX25-CP1-TK1A 雷ちゃん
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。このシグニのパワーが12000以上の場合、代わりにターン終了時まで、それのパワーを－5000する。
-- （クラフトであるシグニは場を離れるとゲームから除外される）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  -- 이 시그니의 파워는 처리할 때 본다
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,e:GetHandler():GetPower()>=12000 and -5000 or -3000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
