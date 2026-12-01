-- WXDi-P03-085 凶魔　ルカ
-- 【ライズ】あなたの＜悪魔＞のシグニ１体の上に置く（この条件を満たさなければ場に出せない）
-- 【出】《黒》《無》：黒ではない対戦相手のパワー3000以下のすべてのシグニをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,aux.ClassFilter(0,RACE_AKUMA),1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}{C}")
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsColor(COLOR_BLACK) and x:GetPower()<=3000 end,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
  end)
  c:RegisterEffect(e1)
end
