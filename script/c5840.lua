-- WXDi-P14-070 ちゅーにんぐあっぷ！
-- あなたのトラッシュから＜電音部＞のシグニを３枚まで対象とし、それらを場に出す。あなたのセンタールリグがレベル３以上の場合、次の対戦相手のターンの間、あなたの＜電音部＞のシグニは【シャドウ】を得る。（このピースの後に場に出たシグニにも影響を与える）
-- （【シャドウ】を持つシグニは対戦相手によって対象にされない）
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  -- 코스트로 트래시에 둔 카드도 고를 수 있다. 레벨·리미트 제한은 지킨다(FAQ 2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.SetSelectCheck(function(g) return Duel.CanPutAll(g,tp) end)
    local g=Duel.SelectTarget(tp,s.denon,tp,LOCATION_TRASH,0,0,3,nil)
    for x in g:Iter() do if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not (lc and lc:GetLevel()>=3) then return end
    local now=Duel.GetTurnCount()
    -- [の間] 次の対戦相手のターンの間(뒤에 나온 시그니도)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetTargetRange(LOCATION_SZONE,0)
    e1:SetTarget(function(e2,x) return s.denon(x) end)
    e1:SetCondition(function() return Duel.GetTurnCount()==now+1 end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
