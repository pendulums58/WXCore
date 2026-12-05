-- WXDi-P10-004 み～んなではじめるアイドルライフ！ (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の３つから２つまで選ぶ。
-- ①あなたのデッキの上からカードを５枚見る。その中から＜プリパラ＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。その後、手札から＜プリパラ＞のシグニを好きな枚数場に出す。
-- ②対戦相手のシグニ１体を対象とし、あなたの場に＜プリパラ＞のシグニが３体ある場合、それをバニッシュする。
-- ③あなたの場にある＜プリパラ＞のシグニ１体につき【エナチャージ１】をする。
local s,id=GetID()
s.pri=aux.ClassFilter(0,RACE_PRIPARA)  -- ＜プリパラ＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()&2~=0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  -- 위에서부터 차례로(①로 낸 시그니도 ③에서 센다, FAQ 1)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local _,rest=aux.ExcavateToHand(tp,5,s.pri,0,2,true)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
      for _=1,3 do
        local h=Duel.GetMatchingGroup(s.pri,tp,LOCATION_HAND,0,nil)
        local x=Duel.SelectCards(tp,h,0,1):GetFirst()
        if not x or not Duel.PutOnField(x,tp) then break end
      end
    end
    if m&2~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) and Duel.GetMatchingGroup(s.pri,tp,LOCATION_SZONE,0,nil):GetCount()>=3 then Duel.Banish(tc) end
    end
    if m&4~=0 then
      local n=Duel.GetMatchingGroup(s.pri,tp,LOCATION_SZONE,0,nil):GetCount()
      if n>0 then Duel.EnaCharge(tp,n) end
    end
  end)
  c:RegisterEffect(e1)
end
