-- WXDi-P09-004 カウントダウン・ヒールズ (ピース)
-- クラス１つを宣言する。その後、あなたのトラッシュから宣言したクラスを持ち《ガードアイコン》を持たない、レベル１、レベル２、レベル３のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 클래스 선언은 고른 대상이 함께 가진 種族로 대신한다(＜天使＞면 ＜精像：天使＞·＜奏像：天使＞ 모두, FAQ 1). 트래시에 없는 클래스를 선언해도 얻는 것이 없다
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetSelectCheck(function(g) return aux.DistinctLevels(g) and s.common(g) end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() and x:IsLevelBetween(1,3) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
end
-- 모두 같은 種族를 하나 이상 가진다
function s.common(g)
  local set
  for x in g:Iter() do
    local mine={}
    for _,k in ipairs(x:GetClasses()) do if k&0xffff~=0 then mine[k&0xffff]=true end end
    if set then for k in pairs(set) do if not mine[k] then set[k]=nil end end else set=mine end
  end
  return set==nil or next(set)~=nil
end
