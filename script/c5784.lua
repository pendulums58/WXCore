-- WXDi-P14-004 ハピネス・フロート
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の２つから１つを選ぶ。
-- ①あなたのエナゾーンからシグニを２枚まで対象とし、それらを場に出す。ターン終了時まで、あなたのすべてのシグニは【Ｓランサー】を得る。
-- ②あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルする。あなたのセンタールリグのレベル１につき【エナチャージ２】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      Duel.SetSelectCheck(function(g) return Duel.CanPutAll(g,tp) end)
      local g=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,2,nil)
      for x in g:Iter() do if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end end
      -- [まで] 그때 장에 있는 시그니만(FAQ 1)
      for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do aux.GrantKeyword(e,x,EFFECT_S_LANCER) end
    else
      Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp)
      local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
      local n=lc and lc:GetLevel() or 0
      if n>0 then Duel.EnaCharge(tp,2*n) end
    end
  end)
  c:RegisterEffect(e1)
end
