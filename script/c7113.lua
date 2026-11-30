-- WXK11-042 中罠　ブラジャック
-- 【常】：あなたのターンの間、対戦相手は自分のシグニの効果によってシグニを新たに場に出せない。
-- 【自】《ターン１回》：このシグニがアタックしたとき、あなたの他の共通するレベルを持つ対象の黒のシグニ２体をバニッシュしてもよい。そうした場合、それらと同じレベルの対象の対戦相手のシグニ１体をバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_PUT_NONHAND)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetSelectCheck(function(g) local lv for x in g:Iter() do if lv and x:GetLevel()~=lv then return false end lv=x:GetLevel() end return true end)
    local mine=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_SZONE,0,0,2,e:GetHandler())
    if mine:GetCount()==2 then
      local lv=mine:GetFirst():GetLevel()
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e2:SetOperation(function(e,tp)
    local mine,opp=Group.CreateGroup(),nil
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:GetControler()==tp then mine:AddCard(x) else opp=x end
      end
    end
    if mine:GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.Banish(mine)==2 and opp then Duel.Banish(opp) end
  end)
  c:RegisterEffect(e2)
end
