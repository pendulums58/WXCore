-- WXDi-P11-056 ウトゥルス・テリトリー
-- 以下の２つから１つを選ぶ。
-- ①あなたのトラッシュからレベル２以下の＜天使＞のシグニとレベル２以下の＜古代兵器＞のシグニをそれぞれ１枚まで対象とし、それらを手札に加える。
-- ②あなたの場に《融合せし極門　ウトゥルス//メモリア》がある場合、対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    e:SetLabel(Duel.SelectModes(tp,1,1,aux.Stringid(id,0),aux.Stringid(id,1))[1])
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local got=Group.CreateGroup()
      for _,race in ipairs{RACE_TENSHI,RACE_KODAIHEIKI} do
        local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsClass(0,race) and y:IsLevelBetween(1,2) and not got:IsContains(y) end,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
        if x then got:AddCard(x) end
      end
      if got:GetCount()>0 then Duel.SendToHand(got) end
      return
    end
    -- 아래에 있거나 붙어 있는 것은 장에 있는 것이 아니다(FAQ 1)
    if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsCardName(5606) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
