-- WXDi-P09-004 カウントダウン・ヒールズ (ピース)
-- クラス１つを宣言する。その後、あなたのトラッシュから宣言したクラスを持ち《ガードアイコン》を持たない、レベル１、レベル２、レベル３のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 種族를 선언한다(＜天使＞면 ＜精像：天使＞·＜奏像：天使＞ 모두, FAQ 1). 그 뒤 그 클래스를 가진 시그니를 대상으로
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local cls=Duel.AnnounceClass(tp)
    Duel.SetSelectCheck(aux.DistinctLevels)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(cls>>16,cls&0xffff) and not x:HasGuardIcon() and x:IsLevelBetween(1,3) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
end
