-- WX26-P1-056 コードドリフト　ファイトラ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜乗機＞のシグニがある場合、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー10000以下のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
-- ②あなたのアップ状態の《レイラ＝デッドヒート》１体をダウンしてもよい。そうした場合、対戦相手にダメージを与える。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_JOUKI) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) and Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) then
        if Duel.PayEna(tp,"{R}") then Duel.Banish(tc,REASON_EFFECT) end
      end
    else
      local lg=Duel.GetMatchingGroup(function(x) return x:GetCode()==4291 and x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
      if lg:GetCount()>0 and Duel.SelectYesNo(tp) then
        local lc=Duel.SelectCards(tp,lg,1,1):GetFirst()
        if lc then Duel.Down(lc,REASON_EFFECT) if lc:IsDown() then Duel.Damage(1-tp,1,e:GetHandler()) end end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
