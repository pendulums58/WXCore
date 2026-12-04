-- WXDi-P08-002 Colorful Wish (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたの場に白のルリグがいる場合、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。
-- その後、あなたの場に緑のルリグがいる場合、対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。
-- その後、あなたの場に黒のルリグがいる場合、あなたのトラッシュからレベル２のシグニとレベル３のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 바니시로 트리거한 능력은 이 피스를 끝까지 처리한 뒤(FAQ 2)
  e1:SetOperation(function(e,tp)
    if s.LrigColor(tp,COLOR_WHITE) then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
    if s.LrigColor(tp,COLOR_GREEN) then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    end
    if s.LrigColor(tp,COLOR_BLACK) then
      Duel.SetSelectCheck(function(g)
        local n2=g:Filter(function(x) return x:IsLevelBetween(2,2) end,nil):GetCount()
        return n2<=1 and g:GetCount()-n2<=1
      end)
      local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(2,3) end,tp,LOCATION_TRASH,0,0,2,nil)
      if g:GetCount()>0 then Duel.SendToHand(g) end
    end
  end)
  c:RegisterEffect(e1)
end
-- 「あなたの場に…色のルリグがいる場合」
function s.LrigColor(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
