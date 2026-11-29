-- WXEX2-22 誘蘭の鍵主　ウムル＝フェム
-- 【常】：場以外のあなたの領域にあるカードは、クラッシュ以外の対戦相手の効果によって他の領域に移動しない。
-- 【出】：あなたのトラッシュから＜古代兵器＞のシグニを３枚まで対象とし、それらを場に出す。
-- 【起】《アタックフェイズアイコン》エクシード１：対戦相手のシグニ１体を対象とし、それをトラッシュに置く。この方法でトラッシュに置いたシグニのレベル１につきあなたのデッキの上からカードを１枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 장 밖의 내 카드는 크러시 말고 상대 효과로 다른 영역에 가지 않는다(크러시는 효과 이동이 아니다)
  local e0=aux.NoMoveByOpp(c,aux.Ability(id,0),aux.LOCATION_NONFIELD,0)
  e0:SetRange(LOCATION_LRIG)
  c:RegisterEffect(e0)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KODAIHEIKI),tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e2)
  -- 장에 있을 때의 레벨(FAQ 5)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetExceedCost(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lv=tc:GetLevel()
    if Duel.SendToTrash(tc,REASON_EFFECT)>0 then Duel.SendToTrash(Duel.GetDecktopGroup(tp,lv),REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
