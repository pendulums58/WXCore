-- WXDi-P12-003 LANCER IN THE DARK (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルし、【エナチャージ２】をする。その後、あなたのエナゾーンから《ディソナアイコン》のシグニを２枚まで対象とし、それらを場に出す。
-- その後、あなたの《ディソナアイコン》のシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
local s,id=GetID()
function s.dis(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 「その後」라 에나 차지로 놓인 카드도 고를 수 있다(FAQ 1)
  e1:SetOperation(function(e,tp)
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp)
    Duel.EnaCharge(tp,2)
    for x in Duel.SelectTarget(tp,s.dis,tp,LOCATION_ENA,0,0,2,nil):Iter() do Duel.PutOnField(x,tp) end
    local tc=Duel.SelectTarget(tp,s.dis,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if tc then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
