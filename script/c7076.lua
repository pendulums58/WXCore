-- WXK11-005 オリジナル・サプライズ
-- 各プレイヤーは自分のデッキの上からカードを５枚トラッシュに置く。その後、あなたは以下の２つから１つを選ぶ。あなたのトラッシュにカードが２５枚以上ある場合、代わりに２つまで選ぶ。
-- ①あなたのトラッシュからレベル３以下のシグニ１枚を対象とし、それを場に出す。
-- ②ターン終了時まで、対戦相手のすべてのシグニのパワーを対戦相手のセンタールリグのレベル１につき－2000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    -- 리프레시는 처리가 끝난 뒤(FAQ 1)
    for _,p in ipairs{tp,1-tp} do Duel.SendToTrash(Duel.GetDecktopGroup(p,5),REASON_EFFECT) end
    local most=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()>=25 and 2 or 1
    for _,m in ipairs(Duel.SelectModes(tp,1,most,aux.Stringid(id,0),aux.Stringid(id,1))) do
      if m==0 then
        -- 방금 트래시에 놓인 시그니도 대상(FAQ 2)
        local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,3) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
        if tc then Duel.PutOnField(tc,tp) end
      else
        -- [まで] 지금 있는 상대 시그니만, 값도 지금 정한다(FAQ 3)
        local oc=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LRIG,0,nil):GetFirst()
        local v=-2000*(oc and oc:GetLevel() or 0)
        for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do aux.AddPower(e,x,v) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
