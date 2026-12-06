-- WX24-P2-002 ホワイト・ウィッシュ
-- このアーツを使用する際、あなたのルリグデッキから白のアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《白×3》減る。
-- 対戦相手のシグニ１体と、そのシグニと同じレベルの対戦相手のルリグ１体を対象とし、ターン終了時まで、それらは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.ArtsDiscount(e1,COLOR_WHITE,"{W}{W}{W}")
  -- 시그니를 고르지 못하면 루리그도 고르지 못한다(FAQ 1). 같은 레벨 루리그가 없으면 시그니만(FAQ 2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    s.a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    local lv=s.a and s.a:GetLevel()
    s.b=lv and Duel.SelectTarget(tp,function(x) return x:GetLevel()==lv end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst() or nil
  end)
  e1:SetOperation(function(e)
    for _,x in ipairs{s.a or false,s.b or false} do
      if x and x:IsRelateToEffect(e) then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end
    end
  end)
  c:RegisterEffect(e1)
end
