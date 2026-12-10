-- PR-Di022 TRIGGER OF VICTORY (ピース)
-- 【使用条件】【チーム】＜デウス・エクス・マキナ＞＆全員レベル１以上
-- 対戦相手のライフクロス１枚をクラッシュする。その後、あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    if not Duel.IsTeam(tp,"デウス・エクス・マキナ") then return false end
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      if x:GetLevel()<1 then return false end
    end
    return true
  end)
  -- 라이프 버스트는 이 효과를 끝까지 처리한 뒤(FAQ 1). 대상은 크러시 뒤에 고른다
  e1:SetOperation(function(e,tp)
    Duel.Crush(1-tp,1)
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and not y:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if x then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e1)
end
