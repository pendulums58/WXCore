-- WXDi-P11-075 幻水　遊月//メモリア
-- 【自】：このシグニがアタックしたとき、以下の２つから１つまで選ぶ。
-- ①あなたの手札からレベル１、レベル２、レベル３のシグニを１枚ずつ公開する。そうした場合、【エナチャージ１】をする。
-- ②あなたの手札から＜水獣＞のシグニを３枚公開する。そうした場合、カードを１枚引く。
local s,id=GetID()
function s.lv123(g)
  if g:GetCount()~=3 then return false end
  local seen={}
  for x in g:Iter() do
    local ok=false
    for lv=1,3 do if not seen[lv] and x:IsLevelBetween(lv,lv) then seen[lv]=true ok=true break end end
    if not ok then return false end
  end
  return true
end
-- 패에서 n장을 고르게 하고 check를 채우면 공개. 공개한 묶음(안 하면 빈 묶음)
function s.reveal(tp,filter,check)
  local g=Duel.GetMatchingGroup(filter,tp,LOCATION_HAND,0,nil)
  if g:GetCount()<3 then return Group.CreateGroup() end
  Duel.SetSelectCheck(function(sg) return sg:GetCount()==0 or check(sg) end)
  local sg=Duel.SelectCards(tp,g,0,3)
  if sg:GetCount()>0 then Duel.RevealCards(sg) end
  return sg
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local m=Duel.SelectModes(tp,0,1,aux.Stringid(id,0),aux.Stringid(id,1))[1]
    if m==0 then
      if s.reveal(tp,function(x) return x:IsSigni() and x:IsLevelBetween(1,3) end,s.lv123):GetCount()==3 then Duel.EnaCharge(tp,1) end
    elseif m==1 then
      if s.reveal(tp,aux.ClassFilter(0,RACE_SUIJU),function(sg) return sg:GetCount()==3 end):GetCount()==3 then Duel.Draw(tp,1) end
    end
  end)
  c:RegisterEffect(e1)
end
