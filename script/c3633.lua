-- WX24-P4-053 蒼翠英姫　ラマヌジャン
-- 【自】：あなたのアタックフェイズ開始時、以下の３つから１つを選ぶ。
-- ①あなたの手札の枚数があなたのエナゾーンにあるカードの枚数より少ない場合、カードを１枚引く。
-- ②あなたのエナゾーンにあるカードの枚数があなたの手札の枚数より少ない場合、【エナチャージ１】をする。
-- ③あなたの手札の枚数とあなたのエナゾーンにあるカードの枚数が同じ場合、カードを１枚引き【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local k=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()
    local en=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()
    if k==0 and h<en then Duel.Draw(tp,1)
    elseif k==1 and en<h then Duel.EnaCharge(tp,1)
    elseif k==2 and h==en then Duel.Draw(tp,1) Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
end
