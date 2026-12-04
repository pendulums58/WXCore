-- WXDi-P07-095 ブラック・メモリー (スペル)
-- 以下の２つから１つを選ぶ。
-- ①あなたのトラッシュからレベル２以下のシグニを２枚まで対象とし、それらを場に出す。
-- ②あなたのトラッシュから《惨之遊姫　グズ子//メモリア》とレベル２以下のシグニをそれぞれ１枚まで対象とし、それらを場に出す。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local low=function(x) return x:IsSigni() and x:IsLevelBetween(0,2) end
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      Duel.SelectTarget(tp,low,tp,LOCATION_TRASH,0,0,2,nil)
    else
      -- 《グズ子//メモリア》 1장과 레벨 2 이하 1장(각각 0~1장)
      Duel.SetSelectCheck(function(g)
        local guz=g:Filter(function(x) return x:IsCardName(5364) end,nil):GetCount()
        local lv=g:Filter(function(x) return not x:IsCardName(5364) end,nil):GetCount()
        return guz<=1 and lv<=1
      end)
      Duel.SelectTarget(tp,function(x) return x:IsCardName(5364) or low(x) end,tp,LOCATION_TRASH,0,0,2,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.SendToHand(tc) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
