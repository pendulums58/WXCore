-- WXDi-P03-072 THRILLING
-- このスペルを使用する際、使用コストとして追加でエクシード４を支払ってもよい。（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）
-- カードを２枚引き、手札を１枚捨てる。追加でエクシード４を支払っていた場合、代わりにカードを３枚引く。（エクシード４を支払っていたら「２枚引き１枚捨てる」の代わりに３枚引く）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCost(aux.ExceedOption(4))
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,3) return end
    Duel.Draw(tp,2)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e1)
end
