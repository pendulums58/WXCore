-- WX24-P2-074 壱ノ遊　フウリン
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、あなたの他の＜遊具＞のシグニ１体を場からデッキの一番下に置いてもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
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
  e1:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_SIGNI,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(Duel.SelectCards(tp,g,1,1),false)
    aux.AddPower(e,tc,-5000)
  end)
  c:RegisterEffect(e1)
end
