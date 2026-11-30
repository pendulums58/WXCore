-- WXDi-P00-001 スーパー・ヘルエスタセイバー (ピース)
-- 【使用条件】あなたの場に白と黒のルリグがいる
-- あなたのトラッシュから白と黒と無色のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_WHITE) and s.has(tp,COLOR_BLACK) end)
  -- 코스트로 낸 시그니도 트래시에 있으니 대상으로 할 수 있다(FAQ 2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    for _,col in ipairs({COLOR_WHITE,COLOR_BLACK,0}) do
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and (col==0 and x:GetColor()==0 or col~=0 and x:IsColor(col)) end,tp,LOCATION_TRASH,0,0,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
