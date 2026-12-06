-- WX24-P3-090 凶魔　アオヒゲ
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを３枚トラッシュに置いてもよい。その後、この方法で＜悪魔＞のシグニが１枚以上トラッシュに置かれた場合、対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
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
    if g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsSigni() and x:IsClass(0,RACE_AKUMA) end,nil):GetCount()==0 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc and Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then aux.AddPower(e,tc,-5000) end
  end)
  c:RegisterEffect(e1)
end
