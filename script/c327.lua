-- WXDi-P08-005 デス・ビーム・ディーヴァ (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたの場に赤のルリグがいて対戦相手のセンタールリグがレベル３以上の場合、対戦相手は自分のエナゾーンからカード３枚を選びトラッシュに置く。（２枚以下の場合、それらをすべて選ぶ）
-- その後、あなたの場に青のルリグがいる場合、カードを３枚引く。
-- その後、あなたの場に緑のルリグがいる場合、あなたのシグニ１体を対象とし、ターン終了時まで、それは【ランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    local oc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if s.LrigColor(tp,COLOR_RED) and oc and oc:GetLevel()>=3 then
      local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
      local n=math.min(3,g:GetCount())
      if n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,n,n),REASON_EFFECT) end
    end
    if s.LrigColor(tp,COLOR_BLUE) then Duel.Draw(tp,3) end
    if s.LrigColor(tp,COLOR_GREEN) then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
      if tc then aux.GrantKeyword(e,tc,EFFECT_LANCER) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
-- 「あなたの場に…色のルリグがいる場合」
function s.LrigColor(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
