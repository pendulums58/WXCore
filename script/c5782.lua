-- WXDi-P14-002 CONNECTスピニング
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の４つからあなたのセンタールリグのレベル１につき１つまで選ぶ。
-- ①対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- ②対戦相手のセンタールリグがレベル３以上の場合、対戦相手は自分のエナゾーンからカード３枚を選びトラッシュに置く。（２枚以下の場合、それらをすべて選ぶ）
-- ③手札をすべて捨て、カードを４枚引く。
-- ④手札を２枚捨ててもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 같은 것은 두 번 고를 수 없다(FAQ 1)
  e1:SetDeclare(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local n=math.min(4,lc and lc:GetLevel() or 0)
    local m=0
    if n>0 then for _,i in ipairs(Duel.SelectModes(tp,0,n,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))) do m=m|(1<<i) end end
    e:SetLabel(m)
  end)
  -- 위에서부터 차례로: ①로 바니시한 시그니도 ②로 트래시에 둘 수 있다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    end
    if m&2~=0 then
      local oc=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LRIG,0,nil):GetFirst()
      local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
      local n=math.min(3,g:GetCount())
      if oc and oc:GetLevel()>=3 and n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,n,n),REASON_EFFECT) end
    end
    -- 패가 0장이어도 4장 뽑는다(FAQ 3)
    if m&4~=0 then
      local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
      if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
      Duel.Draw(tp,4)
    end
    -- 2장 버리지 못하면 크러시하지 않는다(FAQ 4)
    if m&8~=0 and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=2 and Duel.SelectYesNo(tp) and aux.Discard(tp,2)==2 then
      Duel.Crush(1-tp,1)
    end
  end)
  c:RegisterEffect(e1)
end
