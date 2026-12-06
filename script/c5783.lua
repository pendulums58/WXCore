-- WXDi-P14-003 ブルー・ナイトショー
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の４つからあなたのセンタールリグのレベル１につき１つまで選ぶ。
-- ①対戦相手のレベル２以下のシグニ１体を対象とし、それをデッキの一番下に置く。
-- ②対戦相手のルリグ１体を対象とし、それを凍結する。
-- ③カードを３枚引く。
-- ④対戦相手の手札を２枚見ないで選び、捨てさせる。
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
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.SendToDeckBottom(tc,false) end
    end
    if m&2~=0 then
      local tc=Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst()
      if tc then Duel.Freeze(tc) end
    end
    if m&4~=0 then Duel.Draw(tp,3) end
    if m&8~=0 then
      local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
      local n=math.min(2,g:GetCount())
      if n>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT+REASON_DISCARD) end
    end
  end)
  c:RegisterEffect(e1)
end
