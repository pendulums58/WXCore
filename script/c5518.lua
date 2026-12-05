-- WXDi-P10-003 ライク・ア・フレンズ (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 対戦相手は手札を１枚捨て、自分のシグニ１体を選びトラッシュに置き、自分のエナゾーンからカード１枚を選びトラッシュに置き、自分のデッキの上からカードを２枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 0장인 부분은 건너뛴다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    aux.Discard(p,1)
    local g=Duel.GetMatchingGroup(Card.IsSigni,p,LOCATION_SZONE,0,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(p,g,1,1),REASON_EFFECT) end
    g=Duel.GetMatchingGroup(nil,p,LOCATION_ENA,0,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(p,g,1,1),REASON_EFFECT) end
    g=Duel.GetDecktopGroup(p,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
