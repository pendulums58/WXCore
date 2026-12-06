-- WX24-P1-009 ダーク・マイアズマ
-- 以下の３つから２つまで選ぶ。
-- ①あなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニを２枚まで対象とし、それらを手札に加える。
-- ②対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－20000する。
-- ③対戦相手のデッキの上からカードを１０枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  -- 코스트로 트래시에 간 카드도 고를 수 있다(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m,col=e:GetLabel(),aux.CenterColor(tp)
    s.a=m&1~=0 and Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp,LOCATION_TRASH,0,0,2,nil) or nil
    s.b=m&2~=0 and Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() or nil
  end)
  -- ②의 0 이하 바니시와 ③의 리프레시는 처리 뒤 룰 처리로 같이(FAQ 2)
  e1:SetOperation(function(e,tp)
    if s.a then
      local g=s.a:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
      if g:GetCount()>0 then Duel.SendToHand(g) end
    end
    if s.b and s.b:IsRelateToEffect(e) then aux.AddPower(e,s.b,-20000) end
    if e:GetLabel()&4~=0 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,10),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
