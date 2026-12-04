-- WXDi-P08-001 アグレッシブな夜 (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたの場に青のルリグがいる場合、対戦相手の手札を見て１枚選び、捨てさせる。
-- その後、あなたの場に緑のルリグがいる場合、【エナチャージ３】をする。
-- その後、あなたの場に黒のルリグがいる場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 대상은 그 효과 직전에 고른다(FAQ 2)
  e1:SetOperation(function(e,tp)
    if s.LrigColor(tp,COLOR_BLUE) then
      local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
      if h:GetCount()>0 then
        Duel.ConfirmCards(tp,h)
        Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD)
      end
    end
    if s.LrigColor(tp,COLOR_GREEN) then Duel.EnaCharge(tp,3) end
    if s.LrigColor(tp,COLOR_BLACK) then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-15000) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
-- 「あなたの場に…色のルリグがいる場合」
function s.LrigColor(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
