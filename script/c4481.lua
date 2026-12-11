-- WXDi-CP01-001 世怜音女学院　After School
-- このピースを使用する際、使用コストとして追加でエクシード４を支払ってもよい。（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）
-- あなたのデッキの上からカードを５枚見る。その中から＜バーチャル＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。追加でエクシード４を支払っていた場合、【エナチャージ１】をする。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(4))
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,virtual,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if e:GetLabel()==1 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
end
