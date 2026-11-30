-- WXK09-091 星銀の童話　ハイリム
-- 【出】：あなたのトラッシュから対象の＜美巧＞のシグニ３枚をデッキに加えてシャッフルする。この方法で《星銀の童話　バズイール》と《星銀の童話　ブロト》をデッキに加えた場合、ターン終了時まで、対象の対戦相手のシグニ１体のパワーを－8000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_BIKOU) end,tp,LOCATION_TRASH,0,3,3,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp,eg)
    local all=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local g=all:Filter(function(x) return x:IsLocation(LOCATION_TRASH) end,nil)
    local tc=all:Filter(function(x) return x:IsLocation(LOCATION_SZONE) end,nil):GetFirst()
    if g:GetCount()==0 then return end
    Duel.SendToDeckShuffle(g)
    local a,b=false,false
    for x in g:Iter() do
      if x:IsLocation(LOCATION_MDECK) then
        if x:IsCardName(6967) then a=true end
        if x:IsCardName(6969) then b=true end
      end
    end
    if a and b and tc then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(e1)
end
