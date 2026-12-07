-- WX25-P3-092 幻竜　ニジェール
-- 【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。
-- ①あなたのデッキの一番上を公開する。そのカードが＜龍獣＞のシグニの場合、【エナチャージ１】をする。
-- ②あなたの場に赤の＜龍獣＞のシグニがある場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local g=aux.RevealTop(tp,1)
      local x=g:GetFirst()
      if x and x:IsSigni() and x:IsClass(0,RACE_RYUJU) then Duel.EnaCharge(tp,1) end
    elseif Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_RYUJU) and x:IsColor(COLOR_RED) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(e1)
end
