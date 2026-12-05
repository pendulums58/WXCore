-- WXDi-P12-005 UNKNOWN MEMORY (ピース)
-- 以下の３つから１つを選ぶ。あなたの場にそれぞれ共通する色を持つルリグが２体以上いる場合、代わりに２つまで選ぶ。
-- ①対戦相手のレベル２以下のシグニ１体を対象とし、それをバニッシュする。
-- ②カードを２枚引く。
-- ③【エナチャージ２】
local s,id=GetID()
-- 내 루리그 중 색을 함께 가진 두 체가 있는가(무색은 공통 색이 없다)
function s.pair(tp)
  local cols={}
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do cols[#cols+1]=x:GetColor() end
  for i=1,#cols do for j=i+1,#cols do if cols[i]&cols[j]~=0 then return true end end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=Duel.SelectModes(tp,1,s.pair(tp) and 2 or 1,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local bits=0
    for _,k in ipairs(m) do bits=bits|(1<<k) end
    e:SetLabel(bits)
  end)
  -- 고른 것은 ①②③ 순서대로(FAQ 1)
  e1:SetOperation(function(e,tp)
    local bits=e:GetLabel()
    if bits&1~=0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    end
    if bits&2~=0 then Duel.Draw(tp,2) end
    if bits&4~=0 then Duel.EnaCharge(tp,2) end
  end)
  c:RegisterEffect(e1)
end
