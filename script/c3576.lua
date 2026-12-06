-- WX24-P3-088 凶魔　ストラス
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを３枚トラッシュに置いてもよい。この方法で＜悪魔＞のシグニが１枚以上トラッシュに置かれた場合、対戦相手のデッキの上からカードを３枚トラッシュに置く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_MDECK,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local g=Duel.GetDecktopGroup(tp,3)
    Duel.SendToTrash(g,REASON_EFFECT)
    if g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsSigni() and x:IsClass(0,RACE_AKUMA) end,nil):GetCount()>0 then
      Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,3),REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(e2)
end
