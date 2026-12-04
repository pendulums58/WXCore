-- WXDi-P04-071 翠天　サテュロス
-- 【出】エナゾーンから＜天使＞のシグニ３枚をトラッシュに置く：この方法でトラッシュに置いたカードが持つ色が合計３種類以上ある場合、あなたの＜天使＞のシグニ１体を対象とし、ターン終了時まで、それは【ランサー】を得る。
-- （【ランサー】を持つシグニがバトルでシグニをバニッシュしたとき、対戦相手のライフクロスを１枚クラッシュする）
local s,id=GetID()
s.tenshi=aux.ClassFilter(0,RACE_TENSHI)
function s.initial_effect(c)
  -- 코스트가 있으니 하지 않아도 된다. 색이 모자라도 코스트는 낼 수 있다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(s.tenshi,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>=3 end
    local sel=Duel.SelectCards(tp,g,3,3)
    local bits=0
    for x in sel:Iter() do bits=bits|x:GetColor() end
    local n=0
    for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
    e:SetLabel(n)
    Duel.SendToTrash(sel,REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()>=3 then Duel.SelectTarget(tp,s.tenshi,tp,LOCATION_SZONE,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
